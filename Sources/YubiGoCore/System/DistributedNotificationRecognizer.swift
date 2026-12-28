import Foundation

public struct DistributedNotificationEvent: Codable, Hashable, Sendable {
    public var name: String

    public init(name: String) {
        self.name = name
    }
}

public struct DistributedNotificationTrigger: Codable, Hashable, Sendable {
    public var name: String?

    public init(name: String? = nil) {
        self.name = name?.isEmpty == true ? nil : name
    }
}

public struct DistributedNotificationRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: DistributedNotificationEvent,
                          trigger: DistributedNotificationTrigger) -> Bool {
        guard let name = trigger.name, name != "*" else { return true }
        return event.name == name
    }
}
