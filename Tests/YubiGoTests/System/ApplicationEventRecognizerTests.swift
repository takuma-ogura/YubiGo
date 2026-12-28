import Foundation
import Testing
@testable import YubiGoCore

@Suite struct ApplicationEventRecognizerTests {
    @Test func recognizesAppSpecificLifecycleEvent() {
        let recognizer = ApplicationEventRecognizer()
        let trigger = ApplicationEventTrigger(kind: .appDidLaunch, appPath: "/Applications/Safari.app")
        let event = ApplicationEvent(kind: .appDidLaunch,
                                     appPath: "/Applications/Safari.app",
                                     bundleIdentifier: "com.apple.Safari")

        #expect(recognizer.recognize(event, trigger: trigger))
    }

    @Test func rejectsWrongApplicationEventKindOrPath() {
        let recognizer = ApplicationEventRecognizer()
        let trigger = ApplicationEventTrigger(kind: .appDidActivate, appPath: "/Applications/Safari.app")

        #expect(!recognizer.recognize(
            ApplicationEvent(kind: .appDidDeactivate,
                             appPath: "/Applications/Safari.app",
                             bundleIdentifier: "com.apple.Safari"),
            trigger: trigger
        ))
        #expect(!recognizer.recognize(
            ApplicationEvent(kind: .appDidActivate,
                             appPath: "/Applications/Firefox.app",
                             bundleIdentifier: "org.mozilla.firefox"),
            trigger: trigger
        ))
    }

    @Test func recognizesGlobalApplicationAndWindowEvents() {
        let recognizer = ApplicationEventRecognizer()

        #expect(recognizer.recognize(
            ApplicationEvent(kind: .appDidChange, bundleIdentifier: "com.apple.Safari"),
            trigger: ApplicationEventTrigger(kind: .appDidChange)
        ))
        #expect(recognizer.recognize(
            ApplicationEvent(kind: .focusedWindowOrTitleDidChange,
                             bundleIdentifier: "com.apple.Safari",
                             windowIdentifier: "Safari:Example"),
            trigger: ApplicationEventTrigger(kind: .focusedWindowOrTitleDidChange)
        ))
        #expect(recognizer.recognize(
            ApplicationEvent(kind: .specificAppDidCreateWindow,
                             bundleIdentifier: "com.apple.Safari",
                             windowIdentifier: "Safari:New"),
            trigger: ApplicationEventTrigger(kind: .specificAppDidCreateWindow)
        ))
    }
}
