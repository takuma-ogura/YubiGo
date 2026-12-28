public struct TriggerPluginEvent: Codable, Hashable, Sendable {
    public var pluginIdentifier: String
    public var context: [String: String]

    public init(pluginIdentifier: String, context: [String: String] = [:]) {
        self.pluginIdentifier = pluginIdentifier
        self.context = context
    }
}

public struct TriggerPluginTrigger: Codable, Hashable, Sendable {
    public var pluginIdentifier: String?
    public var pluginVariables: [String: String]

    public init(pluginIdentifier: String? = nil, pluginVariables: [String: String] = [:]) {
        self.pluginIdentifier = pluginIdentifier
        self.pluginVariables = pluginVariables
    }
}

public struct TriggerPluginRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: TriggerPluginEvent, trigger: TriggerPluginTrigger) -> Bool {
        guard let expected = trigger.pluginIdentifier?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.pluginIdentifier == expected
    }
}
