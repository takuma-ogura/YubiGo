import Testing
@testable import YubiGoCore

@Suite struct PowerModeServiceTests {
    @Test func parsesPmsetPowerModeOutput() {
        #expect(PowerModeService.mode(fromPMSetOutput: " powermode            0") == .automatic)
        #expect(PowerModeService.mode(fromPMSetOutput: " powermode            1") == .lowPower)
        #expect(PowerModeService.mode(fromPMSetOutput: " powermode            2") == .highPower)
        #expect(PowerModeService.mode(fromPMSetOutput: " lowpowermode         1") == .lowPower)
        #expect(PowerModeService.mode(fromPMSetOutput: " lowpowermode         0") == .automatic)
    }

    @Test func emitsOnlyWhenPowerModeChanges() {
        #expect(PowerModeService.event(previous: .automatic, current: .automatic) == nil)
        #expect(PowerModeService.event(previous: .automatic, current: .highPower) == PowerModeEvent(mode: .highPower))
        #expect(PowerModeService.event(previous: nil, current: .lowPower) == PowerModeEvent(mode: .lowPower))
    }
}
