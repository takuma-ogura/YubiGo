public typealias BluetoothDeviceInfo = USBDeviceInfo
public typealias BluetoothDeviceTriggerKind = USBDeviceTriggerKind
public typealias BluetoothDeviceEvent = USBDeviceEvent
public typealias BluetoothDeviceTrigger = USBDeviceTrigger

public struct BluetoothDeviceRecognizer: Sendable {
    private let usbRecognizer = USBDeviceRecognizer()

    public init() {}

    public func recognize(_ event: BluetoothDeviceEvent, trigger: BluetoothDeviceTrigger) -> Bool {
        usbRecognizer.recognize(event, trigger: trigger)
    }
}
