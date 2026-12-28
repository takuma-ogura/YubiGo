import AppKit

@MainActor public final class SurfaceItemTriggerService {
    public static let shared = SurfaceItemTriggerService()

    private var profile = GestureProfile()
    private let recognizer = SurfaceItemTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: SurfaceItemTriggerEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.surfaceItemTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Surface item \(event.surface.rawValue) \(event.name ?? event.uuid ?? "") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: SurfaceItemTriggerEvent) -> [String: String] {
        var values = ["BTTSurfaceItemSurface": event.surface.rawValue]
        if let uuid = event.uuid { values["BTTSurfaceItemUUID"] = uuid }
        if let name = event.name { values["BTTSurfaceItemName"] = name }
        for (key, value) in event.payload {
            values["BTTSurfaceItem_\(key)"] = value
        }
        return values
    }
}
