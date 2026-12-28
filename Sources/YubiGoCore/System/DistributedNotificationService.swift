import AppKit

@MainActor public final class DistributedNotificationService: NSObject {
    public static let shared = DistributedNotificationService()

    private var profile = GestureProfile()
    private var recognizer = DistributedNotificationRecognizer()
    private var observedNames = Set<String?>()

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        let names = Self.observedNames(in: profile)
        guard names != observedNames else { return }
        DistributedNotificationCenter.default().removeObserver(self)
        observedNames = names
        for name in names {
            DistributedNotificationCenter.default().addObserver(
                self,
                selector: #selector(handle(_:)),
                name: name.map { Notification.Name($0) },
                object: nil,
                suspensionBehavior: .deliverImmediately
            )
        }
    }

    public nonisolated static func event(for notification: Notification) -> DistributedNotificationEvent {
        DistributedNotificationEvent(name: notification.name.rawValue)
    }

    nonisolated static func observedNames(in profile: GestureProfile) -> Set<String?> {
        let names = profile.rules.compactMap { rule -> String?? in
            guard rule.isEnabled, let trigger = rule.configuration?.distributedNotificationTrigger else {
                return nil
            }
            return Optional.some(trigger.name)
        }
        guard !names.isEmpty else { return [] }
        return names.contains(nil) || names.contains(Optional.some("*"))
            ? [nil]
            : Set(names)
    }

    @objc private func handle(_ notification: Notification) {
        let event = Self.event(for: notification)
        guard let action = EventTapService.distributedNotificationAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Distributed notification recognized: \(event.name) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
