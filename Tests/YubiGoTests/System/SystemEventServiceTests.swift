import AppKit
import IOKit.pwr_mgt
import Testing
@testable import YubiGoCore

@Suite struct SystemEventServiceTests {
    @Test func mapsWorkspaceNotificationsToSystemEvents() {
        #expect(SystemEventService.event(forWorkspaceNotification: NSWorkspace.willSleepNotification) == SystemEvent(kind: .beforeMacGoesToSleep))
        #expect(SystemEventService.event(forWorkspaceNotification: NSWorkspace.didWakeNotification) == SystemEvent(kind: .afterMacWakesFromSleep))
        #expect(SystemEventService.event(forWorkspaceNotification: NSWorkspace.sessionDidResignActiveNotification) == SystemEvent(kind: .didLockScreen))
        #expect(SystemEventService.event(forWorkspaceNotification: NSWorkspace.sessionDidBecomeActiveNotification) == SystemEvent(kind: .didUnlockScreen))
        #expect(SystemEventService.event(forWorkspaceNotification: NSWorkspace.activeSpaceDidChangeNotification) == SystemEvent(kind: .activeSpaceDidChange))
    }

    @Test func mapsDistributedNotificationsToSystemEvents() {
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.screensaver.didstart") == SystemEvent(kind: .didStartScreenSaver))
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.screensaver.didstop") == SystemEvent(kind: .didStopScreenSaver))
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.screenIsLocked") == SystemEvent(kind: .didLockScreen))
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.screenIsUnlocked") == SystemEvent(kind: .didUnlockScreen))
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.Spotlight.show") == SystemEvent(kind: .spotlightDidShow))
        #expect(SystemEventService.event(forDistributedNotificationName: "com.apple.Spotlight.hide") == SystemEvent(kind: .spotlightDidHide))
    }

    @Test func mapsClamshellPowerMessagesToSystemEvents() {
        #expect(SystemEventService.events(forPowerMessage: SystemEventService.clamshellStateChangeMessage,
                                          argument: UInt(kClamshellStateBit)) == [SystemEvent(kind: .didCloseLid)])
        #expect(SystemEventService.events(forPowerMessage: SystemEventService.clamshellStateChangeMessage,
                                          argument: 0) == [SystemEvent(kind: .didOpenLid)])
        #expect(SystemEventService.events(forPowerMessage: 0, argument: 0).isEmpty)
    }
}
