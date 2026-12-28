import Testing
@testable import YubiGoCore

struct LogitechCraftCrownRecognizerTests {
    @Test func matchesCrownPhase() {
        let recognizer = LogitechCraftCrownRecognizer()
        let trigger = LogitechCraftCrownTrigger(phase: .rotateLeftSmooth)

        #expect(recognizer.recognize(LogitechCraftCrownEvent(phase: .rotateLeftSmooth, ticks: 2),
                                     trigger: trigger))
        #expect(!recognizer.recognize(LogitechCraftCrownEvent(phase: .rotateRightSmooth, ticks: 2),
                                      trigger: trigger))
    }
}
