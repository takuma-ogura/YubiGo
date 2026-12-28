import AppKit

@MainActor public final class LogitechCraftCrownService {
    public static let shared = LogitechCraftCrownService()

    private var profile = GestureProfile()
    private let recognizer = LogitechCraftCrownRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: LogitechCraftCrownEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.logitechCraftCrownAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Logitech Craft Crown \(event.phase.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: LogitechCraftCrownEvent) -> [String: String] {
        [
            "BTTLogitechCraftCrownPhase": event.phase.rawValue,
            "BTTLogitechCraftCrownTicks": String(event.ticks),
        ]
    }
}
