import Foundation

public struct MIDIEvent: Equatable, Sendable {
    public var command: Int
    public var number: Int
    public var value: Int
    public var channel: Int?
    public var deviceName: String

    public init(command: Int, number: Int, value: Int, channel: Int? = nil, deviceName: String = "*") {
        self.command = command
        self.number = number
        self.value = value
        self.channel = channel
        self.deviceName = deviceName
    }
}

public enum MIDIValueCondition: Codable, Hashable, Sendable {
    case any
    case equal(Int)
    case lessThan(Int)
    case greaterThan(Int)
    case decreasedBy(Int)
    case increasedBy(Int)
    case changedBy(Int)

    func matches(value: Int, previous: Int?) -> Bool {
        switch self {
        case .any: true
        case .equal(let target): value == target
        case .lessThan(let target): value < target
        case .greaterThan(let target): value > target
        case .decreasedBy(let delta): previous.map { $0 - value >= delta } ?? false
        case .increasedBy(let delta): previous.map { value - $0 >= delta } ?? false
        case .changedBy(let delta): previous.map { abs(value - $0) >= delta } ?? false
        }
    }
}

public struct MIDITrigger: Codable, Hashable, Sendable {
    public var command: Int?
    public var number: Int?
    public var deviceName: String?
    public var channel: Int?
    public var valueCondition: MIDIValueCondition
    public var requiredActiveNumbers: Set<Int>
    public var repeatDelay: TimeInterval?
    public var repeatRate: TimeInterval?

    public init(command: Int? = nil,
                number: Int? = nil,
                deviceName: String? = nil,
                channel: Int? = nil,
                valueCondition: MIDIValueCondition = .any,
                requiredActiveNumbers: Set<Int> = [],
                repeatDelay: TimeInterval? = nil,
                repeatRate: TimeInterval? = nil) {
        self.command = command
        self.number = number
        self.deviceName = deviceName
        self.channel = channel
        self.valueCondition = valueCondition
        self.requiredActiveNumbers = requiredActiveNumbers
        self.repeatDelay = repeatDelay
        self.repeatRate = repeatRate
    }

    func matches(_ event: MIDIEvent, previous: Int?, activeNumbers: Set<Int>) -> Bool {
        (command == nil || command == event.command) &&
        (number == nil || number == event.number) &&
        (channel == nil || channel == event.channel) &&
        Self.matches(deviceName: event.deviceName, pattern: deviceName) &&
        requiredActiveNumbers.isSubset(of: activeNumbers) &&
        valueCondition.matches(value: event.value, previous: previous)
    }

    private static func matches(deviceName: String, pattern: String?) -> Bool {
        guard let pattern, pattern != "*" else { return true }
        let parts = pattern.split(separator: "*", omittingEmptySubsequences: false)
        guard parts.count > 1 else { return pattern == deviceName }
        var remainder = deviceName[...]
        for part in parts where !part.isEmpty {
            guard let range = remainder.range(of: part) else { return false }
            remainder = remainder[range.upperBound...]
        }
        return (pattern.first == "*" || deviceName.hasPrefix(parts[0])) &&
        (pattern.last == "*" || deviceName.hasSuffix(parts[parts.count - 1]))
    }
}

public struct MIDIRecognizer: Sendable {
    private struct Key: Hashable {
        var deviceName: String
        var channel: Int?
        var command: Int
        var number: Int
    }

    private var previousValues = [Key: Int]()
    private var activeNumbers = Set<Int>()

    public init() {}

    public mutating func recognize(_ event: MIDIEvent, trigger: MIDITrigger) -> Bool {
        let key = Key(deviceName: event.deviceName, channel: event.channel, command: event.command, number: event.number)
        updateActiveNumbers(event)
        let result = trigger.matches(event, previous: previousValues[key], activeNumbers: activeNumbers)
        previousValues[key] = event.value
        return result
    }

    private mutating func updateActiveNumbers(_ event: MIDIEvent) {
        if event.command == 143 || (event.command == 159 && event.value == 0) || (event.command == 191 && event.value == 0) {
            activeNumbers.remove(event.number)
        } else if event.command == 159 || event.command == 191 {
            activeNumbers.insert(event.number)
        }
    }
}
