import AppKit
import CoreAudio

@MainActor public final class AudioDeviceService {
    public static let shared = AudioDeviceService()

    private var profile = GestureProfile()
    private var recognizer = AudioDeviceRecognizer()
    private var previousOutputDeviceID: UInt32?
    private var previousInputDeviceID: UInt32?
    private var isListening = false

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        previousOutputDeviceID = Self.currentDeviceID(kind: .outputChanged)
        previousInputDeviceID = Self.currentDeviceID(kind: .inputChanged)
        guard !isListening else { return }
        isListening = true
        addListener(selector: kAudioHardwarePropertyDefaultOutputDevice)
        addListener(selector: kAudioHardwarePropertyDefaultInputDevice)
    }

    public nonisolated static func event(kind: AudioDeviceTriggerKind,
                                         previousDeviceID: UInt32?,
                                         currentDeviceID: UInt32?) -> AudioDeviceEvent? {
        guard previousDeviceID != currentDeviceID else { return nil }
        return AudioDeviceEvent(kind: kind, previousDeviceID: previousDeviceID, currentDeviceID: currentDeviceID)
    }

    private func addListener(selector: AudioObjectPropertySelector) {
        var address = Self.address(selector: selector)
        let status = AudioObjectAddPropertyListenerBlock(AudioObjectID(kAudioObjectSystemObject),
                                                         &address,
                                                         .main) { [weak self] _, addresses in
            guard let kind = Self.kind(selector: addresses[0].mSelector) else { return }
            Task { @MainActor in self?.emit(kind: kind) }
        }
        if status != noErr {
            EventTapService.log("Audio device listener failed for \(selector): \(status)")
        }
    }

    private func emit(kind: AudioDeviceTriggerKind) {
        let current = Self.currentDeviceID(kind: kind)
        let previous = previousDeviceID(kind: kind)
        setPreviousDeviceID(current, kind: kind)
        guard let event = Self.event(kind: kind, previousDeviceID: previous, currentDeviceID: current),
              let action = EventTapService.audioDeviceAction(event: event,
                                                             profile: profile,
                                                             frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                             recognizer: recognizer) else { return }
        EventTapService.log("Audio device event recognized: \(kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private func previousDeviceID(kind: AudioDeviceTriggerKind) -> UInt32? {
        switch kind {
        case .outputChanged: previousOutputDeviceID
        case .inputChanged: previousInputDeviceID
        }
    }

    private func setPreviousDeviceID(_ id: UInt32?, kind: AudioDeviceTriggerKind) {
        switch kind {
        case .outputChanged: previousOutputDeviceID = id
        case .inputChanged: previousInputDeviceID = id
        }
    }

    private nonisolated static func currentDeviceID(kind: AudioDeviceTriggerKind) -> UInt32? {
        switch kind {
        case .outputChanged: currentDeviceID(selector: kAudioHardwarePropertyDefaultOutputDevice)
        case .inputChanged: currentDeviceID(selector: kAudioHardwarePropertyDefaultInputDevice)
        }
    }

    private nonisolated static func currentDeviceID(selector: AudioObjectPropertySelector) -> UInt32? {
        var deviceID = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var address = Self.address(selector: selector)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject),
                                                &address,
                                                0,
                                                nil,
                                                &size,
                                                &deviceID)
        return status == noErr ? UInt32(deviceID) : nil
    }

    private nonisolated static func kind(selector: AudioObjectPropertySelector) -> AudioDeviceTriggerKind? {
        switch selector {
        case kAudioHardwarePropertyDefaultOutputDevice: .outputChanged
        case kAudioHardwarePropertyDefaultInputDevice: .inputChanged
        default: nil
        }
    }

    private nonisolated static func address(selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector,
                                   mScope: kAudioObjectPropertyScopeGlobal,
                                   mElement: kAudioObjectPropertyElementMain)
    }
}
