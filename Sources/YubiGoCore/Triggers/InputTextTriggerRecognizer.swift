public struct InputTextTriggerEvent: Codable, Hashable, Sendable {
    public var text: String

    public init(text: String) {
        self.text = text
    }
}

public struct InputTextTrigger: Codable, Hashable, Sendable {
    public init() {}
}

public struct InputTextTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: InputTextTriggerEvent, trigger: InputTextTrigger) -> Bool {
        true
    }
}
