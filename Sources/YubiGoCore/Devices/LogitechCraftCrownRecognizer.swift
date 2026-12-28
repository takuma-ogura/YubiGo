public enum LogitechCraftCrownPhase: String, Codable, Hashable, Sendable {
    case tap
    case pressDown
    case pressUp
    case rotateLeftSmooth
    case rotateRightSmooth
    case rotateLeftRatchet
    case rotateRightRatchet
}

public struct LogitechCraftCrownEvent: Codable, Hashable, Sendable {
    public var phase: LogitechCraftCrownPhase
    public var ticks: Int

    public init(phase: LogitechCraftCrownPhase, ticks: Int = 1) {
        self.phase = phase
        self.ticks = ticks
    }
}

public struct LogitechCraftCrownTrigger: Codable, Hashable, Sendable {
    public var phase: LogitechCraftCrownPhase

    public init(phase: LogitechCraftCrownPhase) {
        self.phase = phase
    }
}

public struct LogitechCraftCrownRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: LogitechCraftCrownEvent, trigger: LogitechCraftCrownTrigger) -> Bool {
        event.phase == trigger.phase
    }
}
