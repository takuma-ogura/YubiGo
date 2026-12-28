import AppKit

@MainActor public final class ConditionalActivationTriggerService {
    public static let shared = ConditionalActivationTriggerService()

    private var profile = GestureProfile()
    private var recognizer = ConditionalActivationTriggerRecognizer()
    private var states: [String: Bool] = [:]

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        if !profile.rules.contains(where: { $0.configuration?.conditionalActivationTrigger != nil }) {
            states.removeAll()
        }
    }

    public func setGroupActive(_ name: String, isActive: Bool) {
        let previous = states[name]
        states[name] = isActive
        guard let event = Self.event(name: name, previous: previous, current: isActive),
              let action = EventTapService.conditionalActivationTriggerAction(
                event: event,
                profile: profile,
                frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                recognizer: recognizer
              ) else { return }
        EventTapService.log("Conditional activation group \(event.kind.rawValue): \(name) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func event(name: String,
                                         previous: Bool?,
                                         current: Bool) -> ConditionalActivationTriggerEvent? {
        if previous == nil {
            return current ? ConditionalActivationTriggerEvent(kind: .activated, name: name) : nil
        }
        guard previous != current else { return nil }
        return ConditionalActivationTriggerEvent(kind: current ? .activated : .deactivated, name: name)
    }
}
