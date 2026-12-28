import AppKit

@MainActor public final class DockIconTriggerService {
    public static let shared = DockIconTriggerService()

    private var profile = GestureProfile()
    private let recognizer = DockIconTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handleReopen() {
        guard let action = EventTapService.dockIconTriggerAction(
            event: Self.eventForReopen(),
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Dock icon trigger recognized -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func eventForReopen() -> DockIconTriggerEvent {
        DockIconTriggerEvent()
    }
}
