import Foundation

public struct BLEProximityDevice: Codable, Hashable, Sendable {
    public var identifier: String?
    public var name: String?

    public init(identifier: String? = nil, name: String? = nil) {
        self.identifier = identifier?.isEmpty == true ? nil : identifier
        self.name = name?.isEmpty == true ? nil : name
    }
}

public struct BLEProximitySample: Codable, Hashable, Sendable {
    public var device: BLEProximityDevice
    public var rssi: Int
    public var time: TimeInterval

    public init(device: BLEProximityDevice, rssi: Int, time: TimeInterval) {
        self.device = device
        self.rssi = rssi
        self.time = time
    }
}

public enum BLEProximityTriggerKind: String, Codable, Hashable, Sendable {
    case comeClose
    case goAway
    case outOfRange
    case inRangeAgain
}

public struct BLEProximityEvent: Codable, Hashable, Sendable {
    public var kind: BLEProximityTriggerKind
    public var device: BLEProximityDevice

    public init(kind: BLEProximityTriggerKind, device: BLEProximityDevice) {
        self.kind = kind
        self.device = device
    }
}

public struct BLEProximityTrigger: Codable, Hashable, Sendable {
    public var kind: BLEProximityTriggerKind
    public var identifier: String?
    public var namePattern: String?
    public var nearRSSI: Int
    public var awayRSSI: Int
    public var outOfRangeTimeout: TimeInterval

    public init(kind: BLEProximityTriggerKind,
                identifier: String? = nil,
                namePattern: String? = nil,
                nearRSSI: Int = -70,
                awayRSSI: Int = -78,
                outOfRangeTimeout: TimeInterval = 15) {
        self.kind = kind
        self.identifier = identifier?.isEmpty == true ? nil : identifier
        self.namePattern = namePattern?.isEmpty == true ? nil : namePattern
        self.nearRSSI = nearRSSI
        self.awayRSSI = awayRSSI
        self.outOfRangeTimeout = outOfRangeTimeout
    }
}

public struct BLEProximityRecognizer: Sendable {
    private struct State: Sendable {
        var sample: BLEProximitySample
        var isOutOfRange: Bool
    }

    private var states: [String: State] = [:]

    public init() {}

    public mutating func events(for sample: BLEProximitySample,
                                triggers: [BLEProximityTrigger]) -> [BLEProximityEvent] {
        let key = Self.key(for: sample.device)
        let previous = states[key]
        states[key] = State(sample: sample, isOutOfRange: false)
        return triggers.compactMap { trigger in
            guard matches(sample.device, trigger: trigger) else { return nil }
            if previous?.isOutOfRange == true, trigger.kind == .inRangeAgain {
                return BLEProximityEvent(kind: .inRangeAgain, device: sample.device)
            }
            guard let previousRSSI = previous?.sample.rssi else { return nil }
            switch trigger.kind {
            case .comeClose where previousRSSI < trigger.nearRSSI && sample.rssi >= trigger.nearRSSI:
                return BLEProximityEvent(kind: .comeClose, device: sample.device)
            case .goAway where previousRSSI > trigger.awayRSSI && sample.rssi <= trigger.awayRSSI:
                return BLEProximityEvent(kind: .goAway, device: sample.device)
            default:
                return nil
            }
        }.unique()
    }

    public mutating func outOfRangeEvents(now: TimeInterval,
                                          triggers: [BLEProximityTrigger]) -> [BLEProximityEvent] {
        var events: [BLEProximityEvent] = []
        for key in states.keys.sorted() {
            guard var state = states[key], !state.isOutOfRange else { continue }
            let matchedTriggers = triggers.filter { matches(state.sample.device, trigger: $0) }
            guard let timeout = matchedTriggers.map(\.outOfRangeTimeout).min(),
                  now - state.sample.time >= timeout else { continue }
            state.isOutOfRange = true
            states[key] = state
            events += matchedTriggers.filter { $0.kind == .outOfRange }
                .map { _ in BLEProximityEvent(kind: .outOfRange, device: state.sample.device) }
                .unique()
        }
        return events
    }

    public func recognize(_ event: BLEProximityEvent, trigger: BLEProximityTrigger) -> Bool {
        event.kind == trigger.kind && matches(event.device, trigger: trigger)
    }

    private func matches(_ device: BLEProximityDevice, trigger: BLEProximityTrigger) -> Bool {
        if let identifier = trigger.identifier, identifier != device.identifier { return false }
        guard let pattern = trigger.namePattern, pattern != "*" else { return true }
        return device.name?.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private static func key(for device: BLEProximityDevice) -> String {
        device.identifier ?? device.name ?? "unknown"
    }
}

private extension Array where Element: Hashable {
    func unique() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
