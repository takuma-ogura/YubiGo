import Testing
@testable import YubiGoCore

struct NamedTriggerRecognizerTests {
    @Test func matchesKindAndOptionalName() {
        let recognizer = NamedTriggerRecognizer()
        let event = NamedTriggerEvent(kind: .reusableNamedTrigger, name: "quick_note")

        #expect(recognizer.recognize(event, trigger: NamedTrigger(kind: .reusableNamedTrigger, name: "quick_note")))
        #expect(recognizer.recognize(event, trigger: NamedTrigger(kind: .reusableNamedTrigger)))
        #expect(!recognizer.recognize(event, trigger: NamedTrigger(kind: .launcherSimpleJSONItem)))
        #expect(!recognizer.recognize(event, trigger: NamedTrigger(kind: .reusableNamedTrigger, name: "other")))
    }
}
