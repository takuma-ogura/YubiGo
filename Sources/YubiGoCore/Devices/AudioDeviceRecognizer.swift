import Foundation

public enum AudioDeviceTriggerKind: String, Codable, Hashable, Sendable {
    case outputChanged
    case inputChanged
}

public struct AudioDeviceEvent: Codable, Hashable, Sendable {
    public var kind: AudioDeviceTriggerKind
    public var previousDeviceID: UInt32?
    public var currentDeviceID: UInt32?

    public init(kind: AudioDeviceTriggerKind, previousDeviceID: UInt32?, currentDeviceID: UInt32?) {
        self.kind = kind
        self.previousDeviceID = previousDeviceID
        self.currentDeviceID = currentDeviceID
    }
}

public struct AudioDeviceTrigger: Codable, Hashable, Sendable {
    public var kind: AudioDeviceTriggerKind

    public init(kind: AudioDeviceTriggerKind) {
        self.kind = kind
    }
}

public struct AudioDeviceRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: AudioDeviceEvent, trigger: AudioDeviceTrigger) -> Bool {
        event.kind == trigger.kind
    }
}
