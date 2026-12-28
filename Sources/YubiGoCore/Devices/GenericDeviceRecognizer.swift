public struct GenericDeviceEvent: Equatable, Sendable {
    public var deviceName: String
    public var command: String?
    public var values: [String: String]

    public init(deviceName: String, command: String? = nil, values: [String: String] = [:]) {
        self.deviceName = deviceName
        self.command = command
        self.values = values
    }
}

public struct GenericDeviceTrigger: Codable, Hashable, Sendable {
    public var deviceName: String?
    public var command: String?
    public var requiredValues: [String: String]
    public var analyzerScript: String?

    public init(deviceName: String? = nil,
                command: String? = nil,
                requiredValues: [String: String] = [:],
                analyzerScript: String? = nil) {
        self.deviceName = deviceName
        self.command = command
        self.requiredValues = requiredValues
        self.analyzerScript = analyzerScript
    }
}

public struct GenericDeviceRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: GenericDeviceEvent, trigger: GenericDeviceTrigger) -> Bool {
        matches(event.deviceName, pattern: trigger.deviceName) &&
        (trigger.command == nil || trigger.command == event.command) &&
        trigger.requiredValues.allSatisfy { event.values[$0.key] == $0.value }
    }

    func matches(_ value: String, pattern: String?) -> Bool {
        guard let pattern, pattern != "*" else { return true }
        let parts = pattern.split(separator: "*", omittingEmptySubsequences: false)
        guard parts.count > 1 else { return pattern == value }
        var remainder = value[...]
        for part in parts where !part.isEmpty {
            guard let range = remainder.range(of: part) else { return false }
            remainder = remainder[range.upperBound...]
        }
        return (pattern.first == "*" || value.hasPrefix(parts[0])) &&
        (pattern.last == "*" || value.hasSuffix(parts[parts.count - 1]))
    }
}
