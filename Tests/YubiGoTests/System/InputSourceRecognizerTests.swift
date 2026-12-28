import Testing
@testable import YubiGoCore

@Suite struct InputSourceRecognizerTests {
    @Test func matchesInputSourceNameOrIdentifier() {
        let recognizer = InputSourceRecognizer()
        let event = InputSourceEvent(name: "ABC", identifier: "com.apple.keylayout.ABC")

        #expect(recognizer.recognize(event, trigger: InputSourceTrigger(name: "ABC")))
        #expect(recognizer.recognize(event, trigger: InputSourceTrigger(name: "com.apple.keylayout.ABC")))
        #expect(recognizer.recognize(event, trigger: InputSourceTrigger(name: "*")))
        #expect(recognizer.recognize(event, trigger: InputSourceTrigger(name: nil)))
        #expect(!recognizer.recognize(event, trigger: InputSourceTrigger(name: "Japanese - Romaji")))
    }
}
