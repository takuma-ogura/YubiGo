import Testing
@testable import YubiGoCore

struct MenuBarIconTriggerRecognizerTests {
    @Test func matchesKindAndOptionalName() {
        let recognizer = MenuBarIconTriggerRecognizer()
        let event = MenuBarIconTriggerEvent(kind: .appleScript, name: "Status")

        #expect(recognizer.recognize(event, trigger: MenuBarIconTrigger(kind: .appleScript, name: "Status")))
        #expect(recognizer.recognize(event, trigger: MenuBarIconTrigger(kind: .appleScript)))
        #expect(!recognizer.recognize(event, trigger: MenuBarIconTrigger(kind: .shellScript)))
        #expect(!recognizer.recognize(event, trigger: MenuBarIconTrigger(kind: .appleScript, name: "Other")))
    }
}
