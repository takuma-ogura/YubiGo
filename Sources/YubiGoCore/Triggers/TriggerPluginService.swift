import AppKit

@MainActor public final class TriggerPluginService {
    public static let shared = TriggerPluginService()

    private var profile = GestureProfile()
    private let recognizer = TriggerPluginRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: TriggerPluginEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.triggerPluginAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Trigger plugin \(event.pluginIdentifier) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: TriggerPluginEvent) -> [String: String] {
        Dictionary(uniqueKeysWithValues: event.context.map { ("TriggerPlugin_\($0.key)", $0.value) })
    }
}
