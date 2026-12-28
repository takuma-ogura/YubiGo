import AppKit

@MainActor public final class NotificationTriggerService {
    public static let shared = NotificationTriggerService()

    private var profile = GestureProfile()
    private var recognizer = NotificationTriggerRecognizer()
    private var workspaceObserver: NSObjectProtocol?
    private var userNotificationTimer: Timer?
    private var previousUserNotificationState: Data?

    private let readState: () -> Data?

    init(readState: @escaping () -> Data? = NotificationTriggerService.userNotificationStateData) {
        self.readState = readState
    }

    public func start(profile: GestureProfile) {
        self.profile = profile
        let kinds = Set(profile.rules.compactMap { $0.isEnabled ? $0.configuration?.notificationTrigger?.kind : nil })
        if kinds.contains(.workspaceNotification) {
            observeWorkspaceNotifications()
        } else if let workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(workspaceObserver)
            self.workspaceObserver = nil
        }
        if kinds.contains(.userNotificationDidShow) {
            observeUserNotifications()
        } else {
            userNotificationTimer?.invalidate()
            userNotificationTimer = nil
            previousUserNotificationState = nil
            VariableTriggerService.shared.discard(Self.notificationKey)
        }
    }

    public nonisolated static func event(forWorkspaceNotification notification: Notification) -> NotificationTriggerEvent {
        NotificationTriggerEvent(kind: .workspaceNotification, name: notification.name.rawValue)
    }

    public nonisolated static func userNotificationEvent(previousState: Data?,
                                                        currentState: Data) -> NotificationTriggerEvent? {
        guard previousState != currentState else { return nil }
        let notifications = shownUserNotifications(from: currentState)
        guard !notifications.isEmpty else { return nil }
        return NotificationTriggerEvent(kind: .userNotificationDidShow, notifications: notifications)
    }

    public nonisolated static func shownUserNotifications(from data: Data) -> [ShownUserNotification] {
        guard let object = try? JSONSerialization.jsonObject(with: data) else { return [] }
        var result = [ShownUserNotification]()
        collectNotifications(in: object, into: &result)
        return Array(result.uniqued().prefix(20))
    }

    private func observeWorkspaceNotifications() {
        guard workspaceObserver == nil else { return }
        workspaceObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: nil,
                                                                              object: nil,
                                                                              queue: .main) { [weak self] notification in
            let event = NotificationTriggerEvent(kind: .workspaceNotification, name: notification.name.rawValue)
            Task { @MainActor in self?.emit(event) }
        }
    }

    private func observeUserNotifications() {
        guard userNotificationTimer == nil else { return }
        previousUserNotificationState = readState()
        userNotificationTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.pollUserNotifications() }
        }
    }

    func pollUserNotifications() {
        guard userNotificationTimer != nil, let current = readState() else { return }
        defer { previousUserNotificationState = current }
        guard let event = Self.userNotificationEvent(previousState: previousUserNotificationState,
                                                     currentState: current) else { return }
        setLastShownNotifications(event.notifications)
        emit(event)
    }

    private static let notificationKey = "BTTLastShownMacOSUserNotifications"

    private func setLastShownNotifications(_ notifications: [ShownUserNotification]) {
        guard let data = try? JSONEncoder().encode(notifications),
              let json = String(data: data, encoding: .utf8) else { return }
        VariableTriggerService.shared.setVariable(Self.notificationKey, value: json)
    }

    private func emit(_ event: NotificationTriggerEvent) {
        guard let action = EventTapService.notificationTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Notification trigger recognized: \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private nonisolated static func userNotificationStateData() -> Data? {
        try? Data(contentsOf: userNotificationStateURL)
    }

    private nonisolated static var userNotificationStateURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Group Containers/group.com.apple.usernoted/GroupService/NotificationGroupState.json")
    }

    private nonisolated static func collectNotifications(in object: Any, into result: inout [ShownUserNotification]) {
        if let array = object as? [Any] {
            array.forEach { collectNotifications(in: $0, into: &result) }
            return
        }
        guard let dictionary = object as? [String: Any] else { return }
        let notification = ShownUserNotification(
            app: string(in: dictionary, keys: ["app", "bundleIdentifier", "appIdentifier", "application"]),
            title: string(in: dictionary, keys: ["title"]),
            subtitle: string(in: dictionary, keys: ["subtitle"]),
            body: string(in: dictionary, keys: ["body", "message"])
        )
        if !notification.app.isEmpty || !notification.title.isEmpty ||
            !notification.subtitle.isEmpty || !notification.body.isEmpty {
            result.append(notification)
        }
        dictionary.values.forEach { collectNotifications(in: $0, into: &result) }
    }

    private nonisolated static func string(in dictionary: [String: Any], keys: [String]) -> String {
        for key in keys {
            if let value = dictionary[key] as? String { return value }
            if let value = dictionary[key] { return String(describing: value) }
        }
        return ""
    }
}

private extension Sequence where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
