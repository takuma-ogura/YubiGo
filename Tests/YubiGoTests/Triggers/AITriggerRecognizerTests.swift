import Testing
@testable import YubiGoCore

struct AITriggerRecognizerTests {
    @Test func matchesKindAndOptionalName() {
        let recognizer = AITriggerRecognizer()
        let event = AITriggerEvent(kind: .customAgent, name: "Writer")

        #expect(recognizer.recognize(event, trigger: AITrigger(kind: .customAgent, name: "Writer")))
        #expect(recognizer.recognize(event, trigger: AITrigger(kind: .customAgent)))
        #expect(!recognizer.recognize(event, trigger: AITrigger(kind: .scheduled)))
        #expect(!recognizer.recognize(event, trigger: AITrigger(kind: .customAgent, name: "Researcher")))
    }
}
