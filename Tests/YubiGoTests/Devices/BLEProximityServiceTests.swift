import Testing
@testable import YubiGoCore

@Suite struct BLEProximityServiceTests {
    @Test func createsSamplesFromBluetoothFields() {
        let sample = BLEProximityService.sample(identifier: "uuid-1",
                                                name: "Beacon",
                                                rssi: -72,
                                                time: 3)

        #expect(sample == BLEProximitySample(device: BLEProximityDevice(identifier: "uuid-1", name: "Beacon"),
                                             rssi: -72,
                                             time: 3))
    }
}
