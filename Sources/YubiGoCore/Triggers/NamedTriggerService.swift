import AppKit

@MainActor public final class NamedTriggerService {
    public static let shared = NamedTriggerService()

    private var profile = GestureProfile()
    private let recognizer = NamedTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: NamedTriggerEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.namedTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Named trigger \(event.name ?? event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: NamedTriggerEvent) -> [String: String] {
        var values = ["BTTNamedTriggerKind": event.kind.rawValue]
        if let name = event.name { values["BTTNamedTriggerName"] = name }
        for (key, value) in event.payload {
            values["BTTNamedTrigger_\(key)"] = value
        }
        return values
    }
}
