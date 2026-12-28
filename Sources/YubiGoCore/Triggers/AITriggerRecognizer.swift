public enum AITriggerKind: String, Codable, Hashable, Sendable {
    case assistant
    case scheduled
    case customSkill
    case configurationAssistant
    case customAgent
    case customContext
}

public struct AITriggerEvent: Codable, Hashable, Sendable {
    public var kind: AITriggerKind
    public var name: String?
    public var prompt: String?

    public init(kind: AITriggerKind, name: String? = nil, prompt: String? = nil) {
        self.kind = kind
        self.name = name
        self.prompt = prompt
    }
}

public struct AITrigger: Codable, Hashable, Sendable {
    public var kind: AITriggerKind
    public var name: String?

    public init(kind: AITriggerKind, name: String? = nil) {
        self.kind = kind
        self.name = name
    }
}

public struct AITriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: AITriggerEvent, trigger: AITrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let expected = trigger.name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.name?.caseInsensitiveCompare(expected) == .orderedSame
    }
}
