import Testing
@testable import YubiGoCore

@Suite struct PowerModeRecognizerTests {
    @Test func matchesSpecificAndAllPowerModes() {
        let recognizer = PowerModeRecognizer()
        let lowPowerEvent = PowerModeEvent(mode: .lowPower)

        #expect(recognizer.recognize(lowPowerEvent, trigger: PowerModeTrigger(mode: .all)))
        #expect(recognizer.recognize(lowPowerEvent, trigger: PowerModeTrigger(mode: .lowPower)))
        #expect(recognizer.recognize(lowPowerEvent, trigger: PowerModeTrigger(mode: .highPower)) == false)
    }
}
