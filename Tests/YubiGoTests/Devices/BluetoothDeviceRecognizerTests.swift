import Testing
@testable import YubiGoCore

@Suite struct BluetoothDeviceRecognizerTests {
    @Test func matchesKindNameSerialVendorAndProduct() {
        let recognizer = BluetoothDeviceRecognizer()
        let device = BluetoothDeviceInfo(name: "Magic Trackpad",
                                         serial: "aa-bb-cc",
                                         vendorID: 0x004C,
                                         productID: 0x0265)
        let trigger = BluetoothDeviceTrigger(kind: .connected,
                                             namePattern: "Magic.*",
                                             serial: "aa-bb-cc",
                                             vendorID: 0x004C,
                                             productID: 0x0265)

        #expect(recognizer.recognize(BluetoothDeviceEvent(kind: .connected, device: device), trigger: trigger))
        #expect(!recognizer.recognize(BluetoothDeviceEvent(kind: .disconnected, device: device), trigger: trigger))
        #expect(!recognizer.recognize(BluetoothDeviceEvent(kind: .connected,
                                                          device: BluetoothDeviceInfo(name: "Keyboard", vendorID: 0x004C)),
                                      trigger: trigger))
    }
}
