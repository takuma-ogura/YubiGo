import Testing
@testable import YubiGoCore

@Suite struct ConditionalActivationTriggerServiceTests {
    @Test func emitsOnlyOnStateTransitions() {
        #expect(ConditionalActivationTriggerService.event(name: "Work",
                                                         previous: nil,
                                                         current: true) == ConditionalActivationTriggerEvent(
                                                            kind: .activated,
                                                            name: "Work"
                                                         ))
        #expect(ConditionalActivationTriggerService.event(name: "Work",
                                                         previous: true,
                                                         current: true) == nil)
        #expect(ConditionalActivationTriggerService.event(name: "Work",
                                                         previous: true,
                                                         current: false) == ConditionalActivationTriggerEvent(
                                                            kind: .deactivated,
                                                            name: "Work"
                                                         ))
        #expect(ConditionalActivationTriggerService.event(name: "Work",
                                                         previous: nil,
                                                         current: false) == nil)
    }
}
