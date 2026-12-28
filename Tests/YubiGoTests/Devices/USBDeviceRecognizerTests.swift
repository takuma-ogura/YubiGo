import Testing
@testable import YubiGoCore

@Suite struct USBDeviceRecognizerTests {
    @Test func matchesKindNameSerialVendorAndProduct() {
        let recognizer = USBDeviceRecognizer()
        let device = USBDeviceInfo(name: "YubiKey 5C",
                                   serial: "abc123",
                                   vendorID: 0x1050,
                                   productID: 0x0407)
        let trigger = USBDeviceTrigger(kind: .connected,
                                       namePattern: "YubiKey.*",
                                       serial: "abc123",
                                       vendorID: 0x1050,
                                       productID: 0x0407)

        #expect(recognizer.recognize(USBDeviceEvent(kind: .connected, device: device), trigger: trigger))
        #expect(!recognizer.recognize(USBDeviceEvent(kind: .disconnected, device: device), trigger: trigger))
        #expect(!recognizer.recognize(USBDeviceEvent(kind: .connected,
                                                    device: USBDeviceInfo(name: "Keyboard", vendorID: 0x1050, productID: 0x0407)),
                                      trigger: trigger))
    }

    @Test func emptyTriggerMatchesAnyUSBDeviceOfKind() {
        let recognizer = USBDeviceRecognizer()
        let event = USBDeviceEvent(kind: .connected,
                                   device: USBDeviceInfo(name: "USB Receiver",
                                                         vendorID: 0x046D,
                                                         productID: 0xC52B))

        #expect(recognizer.recognize(event, trigger: USBDeviceTrigger(kind: .connected)))
    }
}
