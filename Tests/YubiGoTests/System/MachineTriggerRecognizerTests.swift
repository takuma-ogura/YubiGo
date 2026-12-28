import Testing
@testable import YubiGoCore

struct MachineTriggerRecognizerTests {
    @Test func matchesConfiguredSerialNumber() {
        let recognizer = MachineTriggerRecognizer()
        let trigger = MachineTrigger(serialNumber: "C02TEST12345")

        #expect(recognizer.recognize(MachineTriggerEvent(serialNumber: "C02TEST12345"), trigger: trigger))
        #expect(!recognizer.recognize(MachineTriggerEvent(serialNumber: "OTHER"), trigger: trigger))
    }

    @Test func emptySerialMatchesAnyMachine() {
        let recognizer = MachineTriggerRecognizer()

        #expect(recognizer.recognize(MachineTriggerEvent(serialNumber: "C02TEST12345"),
                                     trigger: MachineTrigger(serialNumber: nil)))
        #expect(recognizer.recognize(MachineTriggerEvent(serialNumber: "C02TEST12345"),
                                     trigger: MachineTrigger(serialNumber: "*")))
    }
}
