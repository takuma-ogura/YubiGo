import Foundation

public enum NotificationTriggerKind: String, Codable, Hashable, Sendable {
    case workspaceNotification
    case userNotificationDidShow
}

public struct ShownUserNotification: Codable, Hashable, Sendable {
    public var app: String
    public var title: String
    public var subtitle: String
    public var body: String

    public init(app: String = "", title: String = "", subtitle: String = "", body: String = "") {
        self.app = app
        self.title = title
        self.subtitle = subtitle
        self.body = body
    }
}

public struct NotificationTriggerEvent: Codable, Hashable, Sendable {
    public var kind: NotificationTriggerKind
    public var name: String?
    public var notifications: [ShownUserNotification]

    public init(kind: NotificationTriggerKind,
                name: String? = nil,
                notifications: [ShownUserNotification] = []) {
        self.kind = kind
        self.name = name
        self.notifications = notifications
    }
}

public struct NotificationTrigger: Codable, Hashable, Sendable {
    public var kind: NotificationTriggerKind

    public init(kind: NotificationTriggerKind) {
        self.kind = kind
    }
}

public struct NotificationTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: NotificationTriggerEvent, trigger: NotificationTrigger) -> Bool {
        event.kind == trigger.kind
    }
}
