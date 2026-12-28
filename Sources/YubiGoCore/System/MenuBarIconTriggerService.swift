import AppKit

@MainActor public final class MenuBarIconTriggerService {
    public static let shared = MenuBarIconTriggerService()

    private var profile = GestureProfile()
    private let recognizer = MenuBarIconTriggerRecognizer()
    private var statusItems = [UUID: NSStatusItem]()
    private var triggers = [UUID: MenuBarIconTrigger]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        rebuildStatusItems()
    }

    public func handle(_ event: MenuBarIconTriggerEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.menuBarIconTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Menu bar icon trigger \(event.name ?? event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: MenuBarIconTriggerEvent) -> [String: String] {
        var values = ["BTTMenuBarIconKind": event.kind.rawValue]
        if let name = event.name { values["BTTMenuBarIconName"] = name }
        for (key, value) in event.payload {
            values["BTTMenuBarIcon_\(key)"] = value
        }
        return values
    }

    private func rebuildStatusItems() {
        for item in statusItems.values {
            NSStatusBar.system.removeStatusItem(item)
        }
        statusItems.removeAll()
        triggers.removeAll()

        for rule in profile.rules where rule.isEnabled {
            guard let trigger = rule.configuration?.menuBarIconTrigger,
                  trigger.kind != .alwaysHidden else { continue }
            let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
            if let button = item.button {
                button.identifier = NSUserInterfaceItemIdentifier(rule.id.uuidString)
                button.target = self
                button.action = #selector(handleStatusItemClick(_:))
                button.image = trigger.sfSymbolName.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: trigger.name) }
                button.title = button.image == nil ? (trigger.name ?? "•") : ""
            }
            statusItems[rule.id] = item
            triggers[rule.id] = trigger
        }
    }

    @objc private func handleStatusItemClick(_ sender: NSStatusBarButton) {
        guard let id = sender.identifier?.rawValue,
              let uuid = UUID(uuidString: id),
              let trigger = triggers[uuid] else { return }
        handle(MenuBarIconTriggerEvent(kind: trigger.kind, name: trigger.name))
    }
}
