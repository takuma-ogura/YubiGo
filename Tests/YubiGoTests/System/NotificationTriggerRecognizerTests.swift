import Testing
@testable import YubiGoCore

@Suite struct NotificationTriggerRecognizerTests {
    @Test func matchesWorkspaceAndUserNotificationKinds() {
        let recognizer = NotificationTriggerRecognizer()
        let workspace = NotificationTrigger(kind: .workspaceNotification)
        let user = NotificationTrigger(kind: .userNotificationDidShow)

        #expect(recognizer.recognize(NotificationTriggerEvent(kind: .workspaceNotification,
                                                             name: "NSWorkspaceDidWakeNotification"),
                                     trigger: workspace))
        #expect(recognizer.recognize(NotificationTriggerEvent(kind: .userNotificationDidShow),
                                     trigger: workspace) == false)
        #expect(recognizer.recognize(NotificationTriggerEvent(kind: .userNotificationDidShow),
                                     trigger: user))
    }
}
