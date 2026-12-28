import Testing
@testable import YubiGoCore

@Suite struct BTTMobileTriggerServiceTests {
    @Test func emitsOnlyOnConnectionStateTransitions() {
        #expect(BTTMobileTriggerService.event(deviceName: "iPad",
                                             previous: nil,
                                             current: true) == BTTMobileTriggerEvent(
                                                kind: .connected,
                                                deviceName: "iPad"
                                             ))
        #expect(BTTMobileTriggerService.event(deviceName: "iPad",
                                             previous: true,
                                             current: true) == nil)
        #expect(BTTMobileTriggerService.event(deviceName: "iPad",
                                             previous: true,
                                             current: false) == BTTMobileTriggerEvent(
                                                kind: .disconnected,
                                                deviceName: "iPad"
                                             ))
        #expect(BTTMobileTriggerService.event(deviceName: "iPad",
                                             previous: nil,
                                             current: false) == nil)
    }
}
