import Testing
@testable import YubiGoCore

@Suite struct BluetoothDeviceServiceTests {
    @Test func createsDeviceInfoFromBluetoothFields() {
        let info = BluetoothDeviceService.deviceInfo(name: "Magic Trackpad",
                                                     address: "AA-BB-CC",
                                                     vendorID: 76,
                                                     productID: 613)

        #expect(info == BluetoothDeviceInfo(name: "Magic Trackpad",
                                           serial: "AA-BB-CC",
                                           vendorID: 76,
                                           productID: 613))
    }
}
