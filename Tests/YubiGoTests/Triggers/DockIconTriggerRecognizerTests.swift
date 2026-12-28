import Testing
@testable import YubiGoCore

struct DockIconTriggerRecognizerTests {
    @Test func recognizesDockIconClick() {
        let recognizer = DockIconTriggerRecognizer()

        #expect(recognizer.recognize(DockIconTriggerEvent(), trigger: DockIconTrigger()))
    }
}
