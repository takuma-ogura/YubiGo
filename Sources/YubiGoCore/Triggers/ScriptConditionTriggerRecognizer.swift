import Foundation

public enum ScriptConditionTriggerKind: String, Codable, Hashable, Sendable {
    case scriptOutputChanged
    case advancedTriggerConditionChanged
}

public struct ScriptConditionTriggerEvent: Codable, Hashable, Sendable {
    public var kind: ScriptConditionTriggerKind
    public var value: String

    public init(kind: ScriptConditionTriggerKind, value: String) {
        self.kind = kind
        self.value = value
    }
}

public struct ScriptConditionTrigger: Codable, Hashable, Sendable {
    public var kind: ScriptConditionTriggerKind
    public var script: String?
    public var conditionData: String?
    public var conditionDescription: String?
    public var checkInterval: Double
    public var triggerForInitialValue: Bool

    public init(kind: ScriptConditionTriggerKind,
                script: String? = nil,
                conditionData: String? = nil,
                conditionDescription: String? = nil,
                checkInterval: Double,
                triggerForInitialValue: Bool) {
        self.kind = kind
        self.script = script
        self.conditionData = conditionData
        self.conditionDescription = conditionDescription
        self.checkInterval = max(0.2, checkInterval)
        self.triggerForInitialValue = triggerForInitialValue
    }
}

public struct ScriptConditionTriggerRecognizer: Sendable {
    private var values = [ScriptConditionTrigger: String]()

    public init() {}

    public mutating func recognize(_ event: ScriptConditionTriggerEvent,
                                   trigger: ScriptConditionTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        return recognize(value: event.value, trigger: trigger)
    }

    public mutating func recognize(value: String, trigger: ScriptConditionTrigger) -> Bool {
        guard let previous = values[trigger] else {
            values[trigger] = value
            return trigger.triggerForInitialValue
        }
        guard previous != value else { return false }
        values[trigger] = value
        return true
    }
}
