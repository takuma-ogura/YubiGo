public enum BTTMobileTriggerKind: String, Codable, Hashable, Sendable {
    case connected
    case disconnected
}

public struct BTTMobileTriggerEvent: Codable, Hashable, Sendable {
    public var kind: BTTMobileTriggerKind
    public var deviceName: String?

    public init(kind: BTTMobileTriggerKind, deviceName: String? = nil) {
        self.kind = kind
        self.deviceName = deviceName
    }
}

public struct BTTMobileTrigger: Codable, Hashable, Sendable {
    public var kind: BTTMobileTriggerKind
    public var deviceName: String?

    public init(kind: BTTMobileTriggerKind, deviceName: String? = nil) {
        self.kind = kind
        self.deviceName = deviceName
    }
}

public struct BTTMobileTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: BTTMobileTriggerEvent, trigger: BTTMobileTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let expected = trigger.deviceName?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.deviceName?.caseInsensitiveCompare(expected) == .orderedSame
    }
}
