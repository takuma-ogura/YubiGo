public struct DockIconTriggerEvent: Codable, Hashable, Sendable {
    public init() {}
}

public struct DockIconTrigger: Codable, Hashable, Sendable {
    public init() {}
}

public struct DockIconTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: DockIconTriggerEvent, trigger: DockIconTrigger) -> Bool {
        true
    }
}
