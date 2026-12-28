import Foundation
import Testing
@testable import YubiGoCore

@Suite struct NotificationTriggerServiceTests {
    @Test func buildsWorkspaceNotificationEventFromNotification() {
        let event = NotificationTriggerService.event(forWorkspaceNotification: Notification(name: Notification.Name("NSWorkspaceDidWakeNotification")))

        #expect(event == NotificationTriggerEvent(kind: .workspaceNotification,
                                                  name: "NSWorkspaceDidWakeNotification"))
    }

    @Test func extractsBTTStyleShownUserNotifications() throws {
        let json = """
        [
          {"app":"com.apple.ScriptEditor2","title":"","subtitle":"","body":"Zipping app for notarization..."},
          {"app":"com.apple.Safari","title":"Build","subtitle":"Done","body":"Tests passed"}
        ]
        """.data(using: .utf8)!

        let notifications = NotificationTriggerService.shownUserNotifications(from: json)

        #expect(notifications == [
            ShownUserNotification(app: "com.apple.ScriptEditor2",
                                  title: "",
                                  subtitle: "",
                                  body: "Zipping app for notarization..."),
            ShownUserNotification(app: "com.apple.Safari",
                                  title: "Build",
                                  subtitle: "Done",
                                  body: "Tests passed"),
        ])
    }

    @Test func emitsUserNotificationEventOnlyForNewNotificationState() {
        let json = Data(#"[{"app":"com.apple.Safari","body":"Ping"}]"#.utf8)

        #expect(NotificationTriggerService.userNotificationEvent(previousState: json,
                                                                 currentState: json) == nil)
        #expect(NotificationTriggerService.userNotificationEvent(previousState: nil,
                                                                 currentState: json) == NotificationTriggerEvent(
                                                                    kind: .userNotificationDidShow,
                                                                    notifications: [
                                                                        ShownUserNotification(app: "com.apple.Safari",
                                                                                              body: "Ping"),
                                                                    ]
                                                                 ))
    }
}

extension NotificationTriggerServiceTests {
    @MainActor @Test func stopsReadingAndClearsNotificationsWhenOnlyWorkspaceRemains() {
        var reads = 0
        let service = NotificationTriggerService { reads += 1; return Data() }
        let workspace = GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .receivedWorkspaceNotification,
                                    action: .appSwitcher, configuration: .init(notificationTrigger: .init(kind: .workspaceNotification)))
        var user = GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .userNotificationDidShow,
                               action: .appSwitcher, configuration: .init(notificationTrigger: .init(kind: .userNotificationDidShow)))
        service.start(profile: .init(rules: [user]))
        #expect(reads == 1)
        let key = "BTTLastShownMacOSUserNotifications"
        VariableTriggerService.shared.setVariable(key, value: "sample")
        user.isEnabled = false
        service.start(profile: .init(rules: [workspace, user]))
        service.pollUserNotifications()
        #expect(reads == 1)
        #expect(VariableTriggerService.shared.stringVariable(key) == nil)
        service.start(profile: .init())
        service.pollUserNotifications()
        #expect(reads == 1)
    }
}
