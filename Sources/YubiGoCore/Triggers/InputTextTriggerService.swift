import AppKit

@MainActor public final class InputTextTriggerService {
    public static let shared = InputTextTriggerService()

    private var profile = GestureProfile()
    private let recognizer = InputTextTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handleText(_ text: String) {
        let event = InputTextTriggerEvent(text: text)
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.inputTextTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Input text trigger recognized -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: InputTextTriggerEvent) -> [String: String] {
        [
            "BTTInputText": event.text,
            "BTTInputTextReceived": event.text,
        ]
    }
}
