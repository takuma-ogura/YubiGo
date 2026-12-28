import Foundation

public struct MachineTriggerEvent: Codable, Hashable, Sendable {
    public var serialNumber: String

    public init(serialNumber: String) {
        self.serialNumber = serialNumber
    }
}

public struct MachineTrigger: Codable, Hashable, Sendable {
    public var serialNumber: String?

    public init(serialNumber: String?) {
        self.serialNumber = serialNumber
    }
}

public struct MachineTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: MachineTriggerEvent, trigger: MachineTrigger) -> Bool {
        guard let expected = trigger.serialNumber?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.serialNumber.compare(expected, options: [.caseInsensitive]) == .orderedSame
    }
}
