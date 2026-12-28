import Testing
@testable import YubiGoCore

@Suite struct LogitechCraftCrownServiceTests {
    @Test func buildsBTTCrownVariables() {
        let event = LogitechCraftCrownEvent(phase: .rotateLeftRatchet, ticks: 3)

        #expect(LogitechCraftCrownService.variables(for: event) == [
            "BTTLogitechCraftCrownPhase": "rotateLeftRatchet",
            "BTTLogitechCraftCrownTicks": "3",
        ])
    }
}
