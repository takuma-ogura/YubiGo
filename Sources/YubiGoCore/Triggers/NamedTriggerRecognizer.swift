public enum NamedTriggerKind: String, Codable, Hashable, Sendable {
    case reusableNamedTrigger
    case launcherSimpleJSONItem
}

public struct NamedTriggerEvent: Codable, Hashable, Sendable {
    public var kind: NamedTriggerKind
    public var name: String?
    public var payload: [String: String]

    public init(kind: NamedTriggerKind, name: String? = nil, payload: [String: String] = [:]) {
        self.kind = kind
        self.name = name
        self.payload = payload
    }
}

public struct NamedTrigger: Codable, Hashable, Sendable {
    public var kind: NamedTriggerKind
    public var name: String?

    public init(kind: NamedTriggerKind, name: String? = nil) {
        self.kind = kind
        self.name = name
    }
}

public struct NamedTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: NamedTriggerEvent, trigger: NamedTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let expected = trigger.name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.name == expected
    }
}
