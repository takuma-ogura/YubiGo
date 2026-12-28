import Testing
@testable import YubiGoCore

@Suite struct SurfaceItemTriggerServiceTests {
    @Test func buildsSurfaceItemVariables() {
        let event = SurfaceItemTriggerEvent(surface: .notchBar,
                                            uuid: "notch-1",
                                            name: "Weather",
                                            payload: ["value": "sunny"])

        #expect(SurfaceItemTriggerService.variables(for: event) == [
            "BTTSurfaceItemSurface": "notchBar",
            "BTTSurfaceItemUUID": "notch-1",
            "BTTSurfaceItemName": "Weather",
            "BTTSurfaceItem_value": "sunny",
        ])
    }
}
