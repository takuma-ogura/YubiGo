import Foundation

public struct USBDeviceInfo: Codable, Hashable, Sendable {
    public var name: String?
    public var serial: String?
    public var vendorID: Int?
    public var productID: Int?

    public init(name: String? = nil, serial: String? = nil, vendorID: Int? = nil, productID: Int? = nil) {
        self.name = name
        self.serial = serial
        self.vendorID = vendorID
        self.productID = productID
    }
}

public enum USBDeviceTriggerKind: String, Codable, Hashable, Sendable {
    case connected
    case disconnected
}

public struct USBDeviceEvent: Codable, Hashable, Sendable {
    public var kind: USBDeviceTriggerKind
    public var device: USBDeviceInfo

    public init(kind: USBDeviceTriggerKind, device: USBDeviceInfo) {
        self.kind = kind
        self.device = device
    }
}

public struct USBDeviceTrigger: Codable, Hashable, Sendable {
    public var kind: USBDeviceTriggerKind
    public var namePattern: String?
    public var serial: String?
    public var vendorID: Int?
    public var productID: Int?

    public init(kind: USBDeviceTriggerKind,
                namePattern: String? = nil,
                serial: String? = nil,
                vendorID: Int? = nil,
                productID: Int? = nil) {
        self.kind = kind
        self.namePattern = namePattern
        self.serial = serial
        self.vendorID = vendorID
        self.productID = productID
    }
}

public struct USBDeviceRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: USBDeviceEvent, trigger: USBDeviceTrigger) -> Bool {
        guard event.kind == trigger.kind,
              matches(event.device.name, pattern: trigger.namePattern),
              matches(event.device.serial, value: trigger.serial),
              matches(event.device.vendorID, value: trigger.vendorID),
              matches(event.device.productID, value: trigger.productID) else { return false }
        return true
    }

    private func matches(_ candidate: String?, pattern: String?) -> Bool {
        guard let pattern, pattern != "*" else { return true }
        return candidate?.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }

    private func matches<T: Equatable>(_ candidate: T?, value: T?) -> Bool {
        value.map { candidate == $0 } ?? true
    }
}
