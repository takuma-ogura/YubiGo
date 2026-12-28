import AppKit
import Testing
@testable import YubiGoCore

@Suite struct ApplicationEventServiceTests {
    @Test func mapsWorkspaceLifecycleNotificationsToApplicationEvents() {
        let app = NSRunningApplication.current

        #expect(ApplicationEventService.events(forWorkspaceNotification: NSWorkspace.didLaunchApplicationNotification,
                                               application: app).map(\.kind) == [.appDidLaunch])
        #expect(ApplicationEventService.events(forWorkspaceNotification: NSWorkspace.didHideApplicationNotification,
                                               application: app).isEmpty)
        #expect(ApplicationEventService.events(forWorkspaceNotification: NSWorkspace.didTerminateApplicationNotification,
                                               application: app).map(\.kind) == [.appDidTerminate])
    }

    @Test func mapsActivationToBTTActivationChangeAndSwitchEvents() {
        let events = ApplicationEventService.events(forWorkspaceNotification: NSWorkspace.didActivateApplicationNotification,
                                                    application: NSRunningApplication.current)

        #expect(events.map(\.kind) == [.appDidActivate, .appDidChange, .switchToApplication])
    }

    @Test func includesApplicationIdentityInWorkspaceEvents() {
        let event = ApplicationEventService.events(forWorkspaceNotification: NSWorkspace.didActivateApplicationNotification,
                                                   application: NSRunningApplication.current).first

        #expect(event?.bundleIdentifier == NSRunningApplication.current.bundleIdentifier)
        #expect(event?.appPath == NSRunningApplication.current.bundleURL?.path)
    }

    @Test func mapsAXWindowNotificationsToApplicationEvents() {
        let app = NSRunningApplication.current

        #expect(ApplicationEventService.events(forAXNotification: kAXFocusedWindowChangedNotification as String,
                                               application: app,
                                               windowTitle: "Main").map(\.kind) == [
            .focusedWindowDidChange,
            .focusedWindowOrTitleDidChange,
            .switchToWindow,
        ])
        #expect(ApplicationEventService.events(forAXNotification: kAXTitleChangedNotification as String,
                                               application: app,
                                               windowTitle: "Renamed").map(\.kind) == [.focusedWindowOrTitleDidChange])
        #expect(ApplicationEventService.events(forAXNotification: kAXWindowCreatedNotification as String,
                                               application: app,
                                               windowTitle: "New").map(\.kind) == [.specificAppDidCreateWindow])
        #expect(ApplicationEventService.events(forAXNotification: kAXUIElementDestroyedNotification as String,
                                               application: app,
                                               windowTitle: "Old").map(\.kind) == [.specificAppDidDestroyWindow])
    }

    @Test func includesWindowIdentityInAXEvents() {
        let event = ApplicationEventService.events(forAXNotification: kAXFocusedWindowChangedNotification as String,
                                                   application: NSRunningApplication.current,
                                                   windowTitle: "Main").first

        #expect(event?.bundleIdentifier == NSRunningApplication.current.bundleIdentifier)
        #expect(event?.appPath == NSRunningApplication.current.bundleURL?.path)
        #expect(event?.windowIdentifier == "Main")
    }
}
