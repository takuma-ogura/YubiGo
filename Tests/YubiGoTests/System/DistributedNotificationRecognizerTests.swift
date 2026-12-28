import Testing
@testable import YubiGoCore

@Suite struct DistributedNotificationRecognizerTests {
    @Test func matchesNotificationName() {
        let recognizer = DistributedNotificationRecognizer()
        let event = DistributedNotificationEvent(name: "com.example.changed")

        #expect(recognizer.recognize(event, trigger: DistributedNotificationTrigger(name: "com.example.changed")))
        #expect(recognizer.recognize(event, trigger: DistributedNotificationTrigger(name: "*")))
        #expect(!recognizer.recognize(event, trigger: DistributedNotificationTrigger(name: "com.example.other")))
    }
}
