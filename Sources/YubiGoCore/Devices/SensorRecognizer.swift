public enum SensorCondition: Codable, Hashable, Sendable {
    case above(Double, retriggerDelta: Double, triggerOnInitial: Bool)
    case below(Double, retriggerDelta: Double, triggerOnInitial: Bool)
    case abruptChange(Double)
    case impact(sensitivity: Double, count: Int)
}

public struct SensorTrigger: Codable, Hashable, Sendable {
    public var metric: String
    public var condition: SensorCondition

    public init(metric: String, condition: SensorCondition) {
        self.metric = metric
        self.condition = condition
    }
}

public struct SensorRecognizer: Sendable {
    private var previousValues = [String: Double]()
    private var firedValues = [SensorTrigger: Double]()
    private var impactTimes = [SensorTrigger: [Double]]()

    public init() {}

    public mutating func recognize(value: Double, metric: String, trigger: SensorTrigger) -> Bool {
        guard metric == trigger.metric else { return false }
        defer { previousValues[metric] = value }
        switch trigger.condition {
        case let .above(threshold, retriggerDelta, triggerOnInitial):
            return thresholdTrigger(value > threshold,
                                    wasCrossed: previousValues[metric].map { $0 > threshold },
                                    value: value,
                                    retriggerDelta: retriggerDelta,
                                    trigger: trigger,
                                    triggerOnInitial: triggerOnInitial)
        case let .below(threshold, retriggerDelta, triggerOnInitial):
            return thresholdTrigger(value < threshold,
                                    wasCrossed: previousValues[metric].map { $0 < threshold },
                                    value: value,
                                    retriggerDelta: retriggerDelta,
                                    trigger: trigger,
                                    triggerOnInitial: triggerOnInitial)
        case let .abruptChange(threshold):
            guard let previous = previousValues[metric] else { return false }
            return abs(value - previous) >= threshold
        case .impact:
            return false
        }
    }

    public mutating func recognizeImpact(score: Double, time: Double, trigger: SensorTrigger) -> Bool {
        guard case let .impact(sensitivity, count) = trigger.condition, score >= sensitivity else { return false }
        let window = 0.4 * Double(max(count, 1))
        let times = ((impactTimes[trigger] ?? []) + [time]).filter { time - $0 <= window }
        if times.count >= count {
            impactTimes[trigger] = []
            return true
        }
        impactTimes[trigger] = times
        return false
    }

    private mutating func thresholdTrigger(_ isCrossed: Bool,
                                           wasCrossed: Bool?,
                                           value: Double,
                                           retriggerDelta: Double,
                                           trigger: SensorTrigger,
                                           triggerOnInitial: Bool) -> Bool {
        guard isCrossed else { return false }
        if wasCrossed == nil { return triggerOnInitial && remember(value, for: trigger) }
        if wasCrossed == false { return remember(value, for: trigger) }
        if let fired = firedValues[trigger], abs(value - fired) >= retriggerDelta {
            return remember(value, for: trigger)
        }
        return false
    }

    private mutating func remember(_ value: Double, for trigger: SensorTrigger) -> Bool {
        firedValues[trigger] = value
        return true
    }
}
