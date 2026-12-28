public enum PowerMode: String, Codable, Hashable, Sendable {
    case all
    case automatic
    case lowPower
    case highPower
}

public struct PowerModeEvent: Codable, Hashable, Sendable {
    public var mode: PowerMode

    public init(mode: PowerMode) {
        self.mode = mode
    }
}

public struct PowerModeTrigger: Codable, Hashable, Sendable {
    public var mode: PowerMode

    public init(mode: PowerMode) {
        self.mode = mode
    }
}

public struct PowerModeRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: PowerModeEvent, trigger: PowerModeTrigger) -> Bool {
        trigger.mode == .all || event.mode == trigger.mode
    }
}
