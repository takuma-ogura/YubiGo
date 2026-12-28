import Foundation

public struct InputSourceEvent: Codable, Hashable, Sendable {
    public var name: String?
    public var identifier: String?

    public init(name: String?, identifier: String?) {
        self.name = name
        self.identifier = identifier
    }
}

public struct InputSourceTrigger: Codable, Hashable, Sendable {
    public var name: String?

    public init(name: String?) {
        self.name = name
    }
}

public struct InputSourceRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: InputSourceEvent, trigger: InputSourceTrigger) -> Bool {
        guard let expected = trigger.name, expected != "*" else { return true }
        return event.name == expected || event.identifier == expected
    }
}
