import Foundation

public enum VariableTriggerKind: String, Codable, Hashable, Sendable {
    case variableValueChanged
    case dynamicJSVariable
}

public struct VariableTriggerEvent: Codable, Hashable, Sendable {
    public var kind: VariableTriggerKind
    public var name: String
    public var value: String?

    public init(kind: VariableTriggerKind, name: String, value: String?) {
        self.kind = kind
        self.name = name
        self.value = value
    }
}

public struct VariableTrigger: Codable, Hashable, Sendable {
    public var kind: VariableTriggerKind
    public var name: String?

    public init(kind: VariableTriggerKind, name: String?) {
        self.kind = kind
        self.name = name
    }
}

public struct VariableTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: VariableTriggerEvent, trigger: VariableTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        return trigger.name == nil || trigger.name == "*" || trigger.name == event.name
    }
}
