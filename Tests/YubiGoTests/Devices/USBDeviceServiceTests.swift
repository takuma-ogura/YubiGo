import Testing
@testable import YubiGoCore

@Suite struct USBDeviceServiceTests {
    @Test func extractsUSBDeviceInfoFromRegistryProperties() {
        let info = USBDeviceService.deviceInfo(properties: [
            "USB Product Name": "YubiKey 5C",
            "kUSBSerialNumberString": "abc123",
            "idVendor": 0x1050,
            "idProduct": 0x0407,
        ])

        #expect(info == USBDeviceInfo(name: "YubiKey 5C",
                                     serial: "abc123",
                                     vendorID: 0x1050,
                                     productID: 0x0407))
    }

    @Test func fallsBackToAlternateUSBPropertyNames() {
        let info = USBDeviceService.deviceInfo(properties: [
            "USB Vendor Name": "Logitech",
            "USB Serial Number": "def456",
            "idVendor": 0x046D,
            "idProduct": 0xC52B,
        ])

        #expect(info == USBDeviceInfo(name: "Logitech",
                                     serial: "def456",
                                     vendorID: 0x046D,
                                     productID: 0xC52B))
    }
}
