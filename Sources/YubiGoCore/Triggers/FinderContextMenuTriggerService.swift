import AppKit

@MainActor public final class FinderContextMenuTriggerService {
    public static let shared = FinderContextMenuTriggerService()

    private var profile = GestureProfile()
    private let recognizer = FinderContextMenuTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: FinderContextMenuTriggerEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.finderContextMenuTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Finder context menu trigger recognized -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: FinderContextMenuTriggerEvent) -> [String: String] {
        var values = [
            "BTTFinderContextMenuTargetPath": event.targetPath,
            "BTTFinderContextMenuSelectedItemPaths": event.selectedItemPaths.joined(separator: ";;"),
        ]
        if let triggeredUUID = event.triggeredUUID {
            values["BTTFinderContextMenuTriggeredUUID"] = triggeredUUID
        }
        return values
    }
}
