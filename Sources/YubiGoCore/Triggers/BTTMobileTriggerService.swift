import AppKit

@MainActor public final class BTTMobileTriggerService {
    public static let shared = BTTMobileTriggerService()

    private var profile = GestureProfile()
    private var recognizer = BTTMobileTriggerRecognizer()
    private var states: [String: Bool] = [:]

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        if !profile.rules.contains(where: { $0.configuration?.bttMobileTrigger != nil }) {
            states.removeAll()
        }
    }

    public func setDeviceConnected(_ deviceName: String, isConnected: Bool) {
        let previous = states[deviceName]
        states[deviceName] = isConnected
        guard let event = Self.event(deviceName: deviceName, previous: previous, current: isConnected),
              let action = EventTapService.bttMobileTriggerAction(
                event: event,
                profile: profile,
                frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                recognizer: recognizer
              ) else { return }
        EventTapService.log("BTT Mobile \(event.kind.rawValue): \(deviceName) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func event(deviceName: String,
                                         previous: Bool?,
                                         current: Bool) -> BTTMobileTriggerEvent? {
        if previous == nil {
            return current ? BTTMobileTriggerEvent(kind: .connected, deviceName: deviceName) : nil
        }
        guard previous != current else { return nil }
        return BTTMobileTriggerEvent(kind: current ? .connected : .disconnected, deviceName: deviceName)
    }
}
