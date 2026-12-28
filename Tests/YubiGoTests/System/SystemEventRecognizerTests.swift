import Testing
@testable import YubiGoCore

@Suite struct SystemEventRecognizerTests {
    @Test func acceptsMatchingSystemEventKind() {
        let recognizer = SystemEventRecognizer()

        #expect(recognizer.recognize(SystemEvent(kind: .beforeMacGoesToSleep),
                                     trigger: SystemEventTrigger(kind: .beforeMacGoesToSleep)))
        #expect(!recognizer.recognize(SystemEvent(kind: .afterMacWakesFromSleep),
                                      trigger: SystemEventTrigger(kind: .beforeMacGoesToSleep)))
    }
}
