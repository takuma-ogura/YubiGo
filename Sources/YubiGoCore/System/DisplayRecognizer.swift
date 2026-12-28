import Foundation

public struct DisplayInfo: Codable, Hashable, Sendable {
    public var id: UInt32
    public var name: String

    public init(id: UInt32, name: String) {
        self.id = id
        self.name = name
    }
}

public struct DisplaySnapshot: Codable, Hashable, Sendable {
    public var displays: Set<DisplayInfo>

    public init(displays: [DisplayInfo]) {
        self.displays = Set(displays)
    }
}

public enum DisplayTriggerKind: String, Codable, Hashable, Sendable {
    case connected
    case disconnected
}

public struct DisplayEvent: Codable, Hashable, Sendable {
    public var kind: DisplayTriggerKind
    public var display: DisplayInfo

    public init(kind: DisplayTriggerKind, display: DisplayInfo) {
        self.kind = kind
        self.display = display
    }
}

public struct DisplayTrigger: Codable, Hashable, Sendable {
    public var kind: DisplayTriggerKind
    public var namePattern: String?

    public init(kind: DisplayTriggerKind, namePattern: String? = nil) {
        self.kind = kind
        self.namePattern = namePattern
    }
}

public struct DisplayRecognizer: Sendable {
    private var previousSnapshot: DisplaySnapshot?

    public init() {}

    public mutating func recognize(_ snapshot: DisplaySnapshot, trigger: DisplayTrigger) -> Bool {
        defer { previousSnapshot = snapshot }
        guard let previousSnapshot else { return false }
        return Self.events(previous: previousSnapshot, current: snapshot).contains {
            recognize($0, trigger: trigger)
        }
    }

    public func recognize(_ event: DisplayEvent, trigger: DisplayTrigger) -> Bool {
        event.kind == trigger.kind && matches(event.display.name, pattern: trigger.namePattern)
    }

    public static func events(previous: DisplaySnapshot, current: DisplaySnapshot) -> [DisplayEvent] {
        let connected = current.displays.subtracting(previous.displays).map {
            DisplayEvent(kind: .connected, display: $0)
        }
        let disconnected = previous.displays.subtracting(current.displays).map {
            DisplayEvent(kind: .disconnected, display: $0)
        }
        return connected + disconnected
    }

    private func matches(_ name: String, pattern: String?) -> Bool {
        guard let pattern, pattern != "*" else { return true }
        return name.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
}
