import Foundation
import Testing
@testable import YubiGoCore

@Suite struct DistributedNotificationServiceTests {
    @Test func createsEventFromNotification() {
        let notification = Notification(name: Notification.Name("com.example.changed"))

        #expect(DistributedNotificationService.event(for: notification) == DistributedNotificationEvent(name: "com.example.changed"))
    }

    @Test func observesOnlyConfiguredNotificationNames() {
        #expect(DistributedNotificationService.observedNames(in: GestureProfile()).isEmpty)

        let profile = GestureProfile(rules: [
            GestureRule(appName: "Example",
                        appBundleID: "com.example.app",
                        gesture: .receivedDistributedNotification,
                        action: .appSwitcher,
                        configuration: GestureConfiguration(distributedNotificationTrigger: DistributedNotificationTrigger(
                            name: "com.example.changed"
                        ))),
            GestureRule(appName: "Disabled",
                        appBundleID: "com.example.disabled",
                        gesture: .receivedDistributedNotification,
                        action: .appSwitcher,
                        configuration: GestureConfiguration(distributedNotificationTrigger: DistributedNotificationTrigger(
                            name: "com.example.disabled"
                        )),
                        isEnabled: false),
        ])

        #expect(DistributedNotificationService.observedNames(in: profile) == Set<String?>(["com.example.changed"]))
    }

    @Test func observesWildcardWhenConfigured() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Example",
                        appBundleID: "com.example.app",
                        gesture: .receivedDistributedNotification,
                        action: .appSwitcher,
                        configuration: GestureConfiguration(distributedNotificationTrigger: DistributedNotificationTrigger(
                            name: "*"
                        ))),
        ])

        #expect(DistributedNotificationService.observedNames(in: profile) == Set<String?>([nil]))
    }
}
