import Foundation

public enum DataTriggerKind: String, Codable, Hashable, Sendable {
    case textSelectionDidChange
    case clipboardContentsChanged
    case clipboardManagerDidAddItem
}

public struct DataTriggerEvent: Codable, Hashable, Sendable {
    public var kind: DataTriggerKind
    public var text: String?

    public init(kind: DataTriggerKind, text: String? = nil) {
        self.kind = kind
        self.text = text
    }
}

public struct DataTrigger: Codable, Hashable, Sendable {
    public var kind: DataTriggerKind

    public init(kind: DataTriggerKind) {
        self.kind = kind
    }
}

public struct DataTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: DataTriggerEvent, trigger: DataTrigger) -> Bool {
        event.kind == trigger.kind
    }
}
