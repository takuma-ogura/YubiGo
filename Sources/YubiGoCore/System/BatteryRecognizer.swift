public struct BatteryState: Codable, Hashable, Sendable {
    public var percent: Double
    public var isACPowered: Bool

    public init(percent: Double, isACPowered: Bool) {
        self.percent = percent
        self.isACPowered = isACPowered
    }
}

public enum BatteryTriggerKind: String, Codable, Hashable, Sendable {
    case below
    case above
    case connectedToAC
    case runningOnBattery
}

public struct BatteryTrigger: Codable, Hashable, Sendable {
    public var kind: BatteryTriggerKind
    public var threshold: Double?

    public init(kind: BatteryTriggerKind, threshold: Double? = nil) {
        self.kind = kind
        self.threshold = threshold
    }
}

public struct BatteryRecognizer: Sendable {
    private var previousState: BatteryState?
    private var seenThresholdTriggers = Set<BatteryTrigger>()

    public init() {}

    public mutating func recognize(_ state: BatteryState, trigger: BatteryTrigger) -> Bool {
        defer { previousState = state }
        switch trigger.kind {
        case .below:
            return threshold(trigger, state) { $0 < $1 }
        case .above:
            return threshold(trigger, state) { $0 > $1 }
        case .connectedToAC:
            return previousState?.isACPowered == false && state.isACPowered
        case .runningOnBattery:
            return previousState?.isACPowered == true && !state.isACPowered
        }
    }

    private mutating func threshold(_ trigger: BatteryTrigger,
                                    _ state: BatteryState,
                                    compare: (Double, Double) -> Bool) -> Bool {
        guard let threshold = trigger.threshold else { return false }
        let wasSeen = seenThresholdTriggers.contains(trigger)
        seenThresholdTriggers.insert(trigger)
        guard wasSeen, let previous = previousState else { return false }
        return !compare(previous.percent, threshold) && compare(state.percent, threshold)
    }
}
