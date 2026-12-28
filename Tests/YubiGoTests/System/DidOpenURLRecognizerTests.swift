import Testing
@testable import YubiGoCore

@Suite struct DidOpenURLRecognizerTests {
    @Test func matchesWildcardAndRegexURLPatterns() {
        let recognizer = DidOpenURLRecognizer()

        #expect(recognizer.recognize(DidOpenURLEvent(url: "https://docs.example.com/a"),
                                     trigger: DidOpenURLTrigger(pattern: "https://*.example.com/*")))
        #expect(recognizer.recognize(DidOpenURLEvent(url: "https://example.com/items/42"),
                                     trigger: DidOpenURLTrigger(pattern: #"^https://example\.com/items/\d+$"#)))
        #expect(recognizer.recognize(DidOpenURLEvent(url: "https://example.com"),
                                     trigger: DidOpenURLTrigger(pattern: "*")))
        #expect(!recognizer.recognize(DidOpenURLEvent(url: "https://other.test"),
                                      trigger: DidOpenURLTrigger(pattern: "https://*.example.com/*")))
    }
}
