import AppKit
import IOKit.hid
import JavaScriptCore

@MainActor public final class GenericDeviceService {
    public static let shared = GenericDeviceService()

    private var profile = GestureProfile()
    private let recognizer = GenericDeviceRecognizer()
    private var hidManager: IOHIDManager?
    private var variableNames = Set<String>()
    private var triggers = [GenericDeviceTrigger]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        stopHIDInput()
        triggers = Self.enabledTriggers(in: profile)
        if !triggers.isEmpty { startHIDInput() }
    }

    private func handle(_ event: GenericDeviceEvent) {
        for (name, value) in Self.variables(for: event) {
            variableNames.insert(name)
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.genericDeviceAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Generic device \(event.deviceName) \(event.command ?? "") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    nonisolated static func enabledTriggers(in profile: GestureProfile) -> [GenericDeviceTrigger] {
        profile.rules.compactMap { $0.isEnabled ? $0.configuration?.genericDeviceTrigger : nil }
    }

    func handleRaw(deviceName: String, reportID: Int, bytes: [UInt8]) {
        let matching = triggers.filter { recognizer.matches(deviceName, pattern: $0.deviceName) }
        guard !matching.isEmpty else { return }
        let event = Self.event(deviceName: deviceName, reportID: reportID, bytes: bytes)
        let scripts = matching.compactMap(\.analyzerScript)
        if scripts.isEmpty { handle(event) }
        for script in scripts {
            if let analyzed = Self.analyzedEvent(event, script: script) {
                handle(analyzed)
            }
        }
    }

    public nonisolated static func variables(for event: GenericDeviceEvent) -> [String: String] {
        var values = ["BTTGenericDeviceName": event.deviceName]
        if let command = event.command { values["BTTGenericDeviceCommand"] = command }
        for (key, value) in event.values {
            values["BTTGenericDevice_\(sanitized(key))"] = value
        }
        return values
    }

    public nonisolated static func event(deviceName: String,
                                         reportID: Int,
                                         bytes: [UInt8]) -> GenericDeviceEvent {
        let hex = bytes.map { String(format: "%02x", $0) }.joined()
        var values = [
            "reportID": String(reportID),
            "hex": hex,
        ]
        for (index, byte) in bytes.enumerated() {
            values["byte\(index)"] = String(byte)
        }
        return GenericDeviceEvent(deviceName: deviceName,
                                  command: "report-\(reportID):\(hex)",
                                  values: values)
    }

    public nonisolated static func analyzedEvent(_ raw: GenericDeviceEvent,
                                                 script: String) -> GenericDeviceEvent? {
        guard let context = JSContext() else { return nil }
        context.setObject(raw.deviceName, forKeyedSubscript: "deviceName" as NSString)
        if let data = try? JSONSerialization.data(withJSONObject: raw.values),
           let json = String(data: data, encoding: .utf8) {
            context.evaluateScript("var raw = JSON.parse(\(Self.javascriptStringLiteral(json)));")
        }
        if let data = try? JSONSerialization.data(withJSONObject: Self.bytes(from: raw)),
           let json = String(data: data, encoding: .utf8) {
            context.evaluateScript("var bytes = JSON.parse(\(Self.javascriptStringLiteral(json)));")
        }
        guard let value = context.evaluateScript(script),
              !value.isNull,
              !value.isUndefined else { return nil }
        let result = value.isObject && !value.hasProperty("command") && !value.hasProperty("values")
            ? value.call(withArguments: [raw.values])
            : value
        guard let result, !result.isNull, !result.isUndefined else { return nil }
        var event = raw
        if result.isString {
            event.command = result.toString()
            return event
        }
        context.setObject(result, forKeyedSubscript: "__metalGenericDeviceResult" as NSString)
        guard let json = context.evaluateScript("JSON.stringify(__metalGenericDeviceResult)")?.toString(),
              let data = json.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let command = object["command"] { event.command = String(describing: command) }
        if let values = object["values"] as? [String: Any] {
            for (key, value) in values {
                event.values[key] = Self.stringValue(value)
            }
        }
        return event
    }

    private nonisolated static func sanitized(_ name: String) -> String {
        String(name.map { $0.isLetter || $0.isNumber || $0 == "_" ? $0 : "_" })
    }

    private nonisolated static func stringValue(_ value: Any) -> String {
        switch value {
        case let bool as Bool:
            return bool ? "true" : "false"
        case let number as NSNumber:
            let double = number.doubleValue
            return double.rounded() == double ? String(Int(double)) : String(double)
        default:
            return String(describing: value)
        }
    }

    private nonisolated static func javascriptStringLiteral(_ string: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [string])
        let encoded = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(encoded.dropFirst().dropLast())
    }

    private nonisolated static func bytes(from event: GenericDeviceEvent) -> [Int] {
        event.values.compactMap { key, value -> (Int, Int)? in
            guard key.hasPrefix("byte"),
                  let index = Int(key.dropFirst(4)),
                  let byte = Int(value) else { return nil }
            return (index, byte)
        }
        .sorted { $0.0 < $1.0 }
        .map(\.1)
    }

    private func stopHIDInput() {
        for name in variableNames { VariableTriggerService.shared.discard(name) }
        variableNames.removeAll()
        guard let manager = hidManager else { return }
        hidManager = nil
        IOHIDManagerRegisterInputReportCallback(manager, nil, nil)
        IOHIDManagerUnscheduleFromRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerClose(manager, 0)
    }

    private func startHIDInput() {
        let manager = IOHIDManagerCreate(kCFAllocatorDefault, 0)
        hidManager = manager
        let names = Set(triggers.map { $0.deviceName ?? "*" })
        if names.contains(where: { $0.contains("*") }) {
            IOHIDManagerSetDeviceMatching(manager, nil)
        } else {
            IOHIDManagerSetDeviceMatchingMultiple(manager, names.map { [kIOHIDProductKey: $0] } as CFArray)
        }
        IOHIDManagerRegisterInputReportCallback(manager, genericDeviceReport, nil)
        IOHIDManagerScheduleWithRunLoop(manager, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        if IOHIDManagerOpen(manager, 0) != kIOReturnSuccess {
            stopHIDInput()
            EventTapService.log("Generic Device HID manager setup failed")
        }
    }
}

private let genericDeviceReport: IOHIDReportCallback = { _, result, sender, _, reportID, report, length in
    guard result == kIOReturnSuccess, let sender, length >= 0 else { return }
    let device = Unmanaged<IOHIDDevice>.fromOpaque(sender).takeUnretainedValue()
    guard CFGetTypeID(device) == IOHIDDeviceGetTypeID() else { return }
    let name = IOHIDDeviceGetProperty(device, kIOHIDProductKey as CFString) as? String ?? "*"
    let bytes = Array(UnsafeBufferPointer(start: report, count: length))
    MainActor.assumeIsolated {
        GenericDeviceService.shared.handleRaw(deviceName: name, reportID: Int(reportID), bytes: bytes)
    }
}
