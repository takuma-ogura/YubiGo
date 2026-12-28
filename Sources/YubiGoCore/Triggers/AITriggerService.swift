import AppKit

@MainActor public final class AITriggerService {
    public static let shared = AITriggerService()

    private var profile = GestureProfile()
    private let recognizer = AITriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: AITriggerEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.aiTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("AI trigger \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: AITriggerEvent) -> [String: String] {
        var values = ["BTTAITriggerKind": event.kind.rawValue]
        if let name = event.name { values["BTTAITriggerName"] = name }
        if let prompt = event.prompt { values["BTTAITriggerPrompt"] = prompt }
        return values
    }
}
