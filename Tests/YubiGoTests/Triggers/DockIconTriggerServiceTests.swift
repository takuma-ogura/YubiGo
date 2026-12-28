import Testing
@testable import YubiGoCore

@Suite struct DockIconTriggerServiceTests {
    @Test func mapsReopenToDockIconEvent() {
        #expect(DockIconTriggerService.eventForReopen() == DockIconTriggerEvent())
    }
}
