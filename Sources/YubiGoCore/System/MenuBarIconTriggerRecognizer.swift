public enum MenuBarIconTriggerKind: String, Codable, Hashable, Sendable {
    case standard
    case appleScript
    case shellScript
    case alwaysHidden
}

public struct MenuBarIconTriggerEvent: Codable, Hashable, Sendable {
    public var kind: MenuBarIconTriggerKind
    public var name: String?
    public var payload: [String: String]

    public init(kind: MenuBarIconTriggerKind, name: String? = nil, payload: [String: String] = [:]) {
        self.kind = kind
        self.name = name
        self.payload = payload
    }
}

public struct MenuBarIconTrigger: Codable, Hashable, Sendable {
    public var kind: MenuBarIconTriggerKind
    public var name: String?
    public var sfSymbolName: String?

    public init(kind: MenuBarIconTriggerKind, name: String? = nil, sfSymbolName: String? = nil) {
        self.kind = kind
        self.name = name
        self.sfSymbolName = sfSymbolName
    }
}

public struct MenuBarIconTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: MenuBarIconTriggerEvent, trigger: MenuBarIconTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let expected = trigger.name?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.name == expected
    }
}
