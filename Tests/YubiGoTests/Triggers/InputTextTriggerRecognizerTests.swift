import Testing
@testable import YubiGoCore

struct InputTextTriggerRecognizerTests {
    @Test func matchesAnyReceivedText() {
        let recognizer = InputTextTriggerRecognizer()

        #expect(recognizer.recognize(InputTextTriggerEvent(text: "hello"), trigger: InputTextTrigger()))
        #expect(recognizer.recognize(InputTextTriggerEvent(text: ""), trigger: InputTextTrigger()))
    }
}
