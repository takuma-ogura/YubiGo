public struct WiFiState: Codable, Hashable, Sendable {
    public var ssid: String?

    public init(ssid: String?) {
        self.ssid = ssid?.isEmpty == true ? nil : ssid
    }
}

public enum WiFiTriggerKind: String, Codable, Hashable, Sendable {
    case connected
    case disconnected
}

public struct WiFiTrigger: Codable, Hashable, Sendable {
    public var kind: WiFiTriggerKind
    public var ssid: String?

    public init(kind: WiFiTriggerKind, ssid: String? = nil) {
        self.kind = kind
        self.ssid = ssid?.isEmpty == true ? nil : ssid
    }
}

public struct WiFiRecognizer: Sendable {
    private var previousState: WiFiState?

    public init() {}

    public mutating func recognize(_ state: WiFiState, trigger: WiFiTrigger) -> Bool {
        defer { previousState = state }
        guard let previousState, previousState.ssid != state.ssid else { return false }
        switch trigger.kind {
        case .connected:
            return matches(state.ssid, trigger: trigger)
        case .disconnected:
            return matches(previousState.ssid, trigger: trigger)
        }
    }

    private func matches(_ ssid: String?, trigger: WiFiTrigger) -> Bool {
        guard let ssid else { return false }
        guard let expected = trigger.ssid, expected != "*" else { return true }
        return ssid == expected
    }
}
