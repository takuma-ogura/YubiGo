public enum ConditionalActivationTriggerKind: String, Codable, Hashable, Sendable {
    case activated
    case deactivated
}

public struct ConditionalActivationTriggerEvent: Codable, Hashable, Sendable {
    public var kind: ConditionalActivationTriggerKind
    public var name: String?

    public init(kind: ConditionalActivationTriggerKind, name: String? = nil) {
        self.kind = kind
        self.name = name
    }
}

public struct ConditionalActivationTrigger: Codable, Hashable, Sendable {
    public var kind: ConditionalActivationTriggerKind
    public var name: String?

    public init(kind: ConditionalActivationTriggerKind, name: String? = nil) {
        self.kind = kind
        self.name = name
    }
}

public struct ConditionalActivationTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: ConditionalActivationTriggerEvent,
                          trigger: ConditionalActivationTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let expected = trigger.name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.name?.caseInsensitiveCompare(expected) == .orderedSame
    }
}
