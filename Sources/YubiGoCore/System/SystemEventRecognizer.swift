public enum SystemEventKind: String, Codable, Hashable, Sendable {
    case beforeMacGoesToSleep
    case afterMacWakesFromSleep
    case didCloseLid
    case didOpenLid
    case didLockScreen
    case didUnlockScreen
    case didStartScreenSaver
    case didStopScreenSaver
    case activeSpaceDidChange
    case spotlightDidShow
    case spotlightDidHide
}

public struct SystemEvent: Codable, Hashable, Sendable {
    public var kind: SystemEventKind

    public init(kind: SystemEventKind) {
        self.kind = kind
    }
}

public struct SystemEventTrigger: Codable, Hashable, Sendable {
    public var kind: SystemEventKind

    public init(kind: SystemEventKind) {
        self.kind = kind
    }
}

public struct SystemEventRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: SystemEvent, trigger: SystemEventTrigger) -> Bool {
        event.kind == trigger.kind
    }
}
