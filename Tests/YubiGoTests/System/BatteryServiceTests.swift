import Testing
@testable import YubiGoCore

@Suite struct BatteryServiceTests {
    @Test func mapsPowerSourceSnapshotToBatteryState() {
        let ac = BatteryService.state(powerSourceType: "AC Power",
                                      currentCapacity: 40,
                                      maxCapacity: 80)
        let battery = BatteryService.state(powerSourceType: "Battery Power",
                                           currentCapacity: 25,
                                           maxCapacity: 100)

        #expect(ac == BatteryState(percent: 50, isACPowered: true))
        #expect(battery == BatteryState(percent: 25, isACPowered: false))
    }

    @Test func rejectsInvalidBatteryCapacitySnapshot() {
        #expect(BatteryService.state(powerSourceType: "AC Power",
                                     currentCapacity: 20,
                                     maxCapacity: 0) == nil)
    }
}
