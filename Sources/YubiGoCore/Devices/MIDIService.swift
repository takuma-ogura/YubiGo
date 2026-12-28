import AppKit
import CoreMIDI

public struct MIDIRepeatPlan: Equatable, Sendable {
    public var action: GestureAction
    public var delay: TimeInterval
    public var rate: TimeInterval

    public init(action: GestureAction, delay: TimeInterval, rate: TimeInterval) {
        self.action = action
        self.delay = delay
        self.rate = rate
    }
}

@MainActor public final class MIDIService {
    public static let shared = MIDIService()

    private var profile = GestureProfile()
    private var recognizer = MIDIRecognizer()
    private var repeatTasks = [RepeatKey: Task<Void, Never>]()
    private var client = MIDIClientRef()
    private var inputPort = MIDIPortRef()
    private var sourceNames = [UnsafeMutableRawPointer]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        startMIDIInput()
    }

    public func handle(_ event: MIDIEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        let actionPlan = EventTapService.midiActionPlan(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: &recognizer
        )
        updateRepeat(for: event, actionPlan: actionPlan)
        guard let action = actionPlan?.action else { return }
        EventTapService.log("MIDI \(event.deviceName) \(event.command)/\(event.number) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private func updateRepeat(for event: MIDIEvent, actionPlan: MIDIActionPlan?) {
        let key = RepeatKey(event)
        if event.command == 143 || (event.command == 159 && event.value == 0) {
            repeatTasks.removeValue(forKey: key)?.cancel()
            return
        }
        guard let repeatPlan = Self.repeatPlan(for: event, actionPlan: actionPlan) else { return }
        repeatTasks.removeValue(forKey: key)?.cancel()
        repeatTasks[key] = Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(repeatPlan.delay * 1_000_000_000))
            while !Task.isCancelled {
                GestureActionExecutor.execute(repeatPlan.action)
                try? await Task.sleep(nanoseconds: UInt64(repeatPlan.rate * 1_000_000_000))
            }
        }
    }

    public nonisolated static func repeatPlan(for event: MIDIEvent,
                                              actionPlan: MIDIActionPlan?) -> MIDIRepeatPlan? {
        guard event.command == 159,
              event.value > 0,
              let actionPlan,
              let rate = actionPlan.trigger.repeatRate,
              rate > 0 else { return nil }
        return MIDIRepeatPlan(action: actionPlan.action,
                              delay: max(0, actionPlan.trigger.repeatDelay ?? 0),
                              rate: rate)
    }

    public nonisolated static func variables(for event: MIDIEvent) -> [String: String] {
        var values = [
            "BTTMIDICommand": String(event.command),
            "BTTMIDINumber": String(event.number),
            "BTTMIDIValue": String(event.value),
            "BTTMIDIDeviceName": event.deviceName,
        ]
        if let channel = event.channel { values["BTTMIDIChannel"] = String(channel) }
        return values
    }

    public nonisolated static func events(fromMIDIBytes bytes: [UInt8],
                                          deviceName: String) -> [MIDIEvent] {
        var events = [MIDIEvent]()
        var index = 0
        while index < bytes.count {
            let status = bytes[index]
            guard status >= 0x80 else {
                index += 1
                continue
            }
            guard status < 0xF0 else {
                index += 1
                continue
            }
            let needed = dataLength(forStatus: status)
            guard index + needed < bytes.count,
                  bytes[(index + 1)...(index + needed)].allSatisfy({ $0 < 0x80 }) else {
                index += 1
                continue
            }
            let command = (status & 0xF0) == 0xD0 ? 207 : Int(status & 0xF0) + 15
            let channel = Int(status & 0x0F)
            let data1 = Int(bytes[index + 1])
            let data2 = needed == 2 ? Int(bytes[index + 2]) : 0
            let event: MIDIEvent
            switch status & 0xF0 {
            case 0xC0:
                event = MIDIEvent(command: command, number: data1, value: 0, channel: channel, deviceName: deviceName)
            case 0xD0:
                event = MIDIEvent(command: command, number: 0, value: data1, channel: channel, deviceName: deviceName)
            default:
                event = MIDIEvent(command: command, number: data1, value: data2, channel: channel, deviceName: deviceName)
            }
            events.append(event)
            index += needed + 1
        }
        return events
    }

    private nonisolated static func dataLength(forStatus status: UInt8) -> Int {
        switch status & 0xF0 {
        case 0xC0, 0xD0: 1
        default: 2
        }
    }

    private func startMIDIInput() {
        guard client == 0 else { return }
        guard MIDIClientCreate("YubiGo! MIDI Client" as CFString, nil, nil, &client) == noErr,
              MIDIInputPortCreate(client, "YubiGo! MIDI Input" as CFString, midiReadProc, nil, &inputPort) == noErr else {
            EventTapService.log("CoreMIDI input setup failed")
            return
        }
        connectMIDISources()
    }

    private func connectMIDISources() {
        releaseSourceNames()
        for index in 0..<MIDIGetNumberOfSources() {
            let source = MIDIGetSource(index)
            let name = Unmanaged.passRetained(MIDISourceName(name: Self.name(for: source))).toOpaque()
            sourceNames.append(name)
            if MIDIPortConnectSource(inputPort, source, name) != noErr {
                Unmanaged<MIDISourceName>.fromOpaque(name).release()
                sourceNames.removeLast()
            }
        }
    }

    private func releaseSourceNames() {
        sourceNames.forEach { Unmanaged<MIDISourceName>.fromOpaque($0).release() }
        sourceNames.removeAll()
    }

    private nonisolated static func name(for endpoint: MIDIEndpointRef) -> String {
        var value: Unmanaged<CFString>?
        guard MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &value) == noErr,
              let name = value?.takeRetainedValue() as String? else { return "*" }
        return name
    }

    private struct RepeatKey: Hashable {
        var deviceName: String
        var channel: Int?
        var number: Int

        init(_ event: MIDIEvent) {
            deviceName = event.deviceName
            channel = event.channel
            number = event.number
        }
    }
}

private final class MIDISourceName: @unchecked Sendable {
    let name: String

    init(name: String) {
        self.name = name
    }
}

private let midiReadProc: MIDIReadProc = { packetList, _, sourceRefCon in
    let deviceName = sourceRefCon.map { Unmanaged<MIDISourceName>.fromOpaque($0).takeUnretainedValue().name } ?? "*"
    var packet = packetList.pointee.packet
    for _ in 0..<packetList.pointee.numPackets {
        let bytes = withUnsafeBytes(of: packet.data) { rawBuffer -> [UInt8] in
            Array(rawBuffer.prefix(Int(packet.length)))
        }
        for event in MIDIService.events(fromMIDIBytes: bytes, deviceName: deviceName) {
            Task { @MainActor in MIDIService.shared.handle(event) }
        }
        packet = MIDIPacketNext(&packet).pointee
    }
}
