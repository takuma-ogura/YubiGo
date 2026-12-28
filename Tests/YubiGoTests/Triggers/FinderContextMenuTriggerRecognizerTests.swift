import Testing
@testable import YubiGoCore

struct FinderContextMenuTriggerRecognizerTests {
    @Test func matchesTriggeredUUIDWhenConfigured() {
        let recognizer = FinderContextMenuTriggerRecognizer()
        let trigger = FinderContextMenuTrigger(triggeredUUID: "menu-1")

        #expect(recognizer.recognize(FinderContextMenuTriggerEvent(targetPath: "/tmp",
                                                                  selectedItemPaths: [],
                                                                  triggeredUUID: "menu-1"),
                                     trigger: trigger))
        #expect(!recognizer.recognize(FinderContextMenuTriggerEvent(targetPath: "/tmp",
                                                                   selectedItemPaths: [],
                                                                   triggeredUUID: "menu-2"),
                                      trigger: trigger))
    }

    @Test func emptyUUIDMatchesAnyFinderMenuItem() {
        let recognizer = FinderContextMenuTriggerRecognizer()
        let event = FinderContextMenuTriggerEvent(targetPath: "/tmp",
                                                  selectedItemPaths: ["/tmp/a.txt"],
                                                  triggeredUUID: "menu-1")

        #expect(recognizer.recognize(event, trigger: FinderContextMenuTrigger(triggeredUUID: nil)))
        #expect(recognizer.recognize(event, trigger: FinderContextMenuTrigger(triggeredUUID: "*")))
    }
}
