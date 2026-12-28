import CoreGraphics
import Foundation
import Testing
@testable import YubiGoCore

@Suite struct GestureActionExecutorTests {
    @Test func plansKeyboardShortcutDownAndUpEvents() {
        let plan = GestureActionExecutor.plan(for: .keyboardShortcut([.command, .shift, .keyT]))

        #expect(plan == [
            .keyDown(.command),
            .keyDown(.shift),
            .keyDown(.keyT),
            .keyUp(.keyT),
            .keyUp(.shift),
            .keyUp(.command),
        ])
    }

    @Test func plansCommandLeftClick() {
        let plan = GestureActionExecutor.plan(for: .commandLeftClick)

        #expect(plan == [
            .keyDown(.command),
            .leftMouseDown,
            .leftMouseUp,
            .keyUp(.command),
        ])
    }

    @Test func plansMouseClickActions() {
        #expect(GestureActionExecutor.plan(for: .mouseClick(.middle)) == [
            .mouseDown(.middle),
            .mouseUp(.middle),
        ])
        #expect(GestureActionExecutor.plan(for: .mouseClick(.left, clickCount: 2, modifiers: [.command])) == [
            .keyDown(.command),
            .mouseDown(.left),
            .mouseUp(.left),
            .mouseDown(.left),
            .mouseUp(.left),
            .keyUp(.command),
        ])
    }

    @Test func plansMouseClickPhaseActions() {
        #expect(GestureActionExecutor.plan(for: .mouseClick(.middle, phase: .down)) == [
            .mouseDown(.middle),
        ])
        #expect(GestureActionExecutor.plan(for: .mouseClick(.middle, phase: .up)) == [
            .mouseUp(.middle),
        ])
        #expect(GestureActionExecutor.plan(for: .mouseClick(.left, modifiers: [.shift], phase: .down)) == [
            .keyDown(.shift),
            .mouseDown(.left),
            .keyUp(.shift),
        ])
    }

    @Test func createsMarkedChordEventsWithExpectedFlags() throws {
        let controlTab = GestureActionExecutor.keyboardShortcutEvents(for: [.control, .tab])
        let controlShiftTab = GestureActionExecutor.keyboardShortcutEvents(for: [.control, .shift, .tab])

        for event in controlTab + controlShiftTab {
            #expect(GestureActionExecutor.isSyntheticKeyboardEvent(event))
            #expect(event.getIntegerValueField(.keyboardEventKeycode) == ShortcutKey.tab.keyCode)
        }
        #expect(controlTab.map(\.type) == [.keyDown, .keyUp])
        #expect(controlShiftTab.map(\.type) == [.keyDown, .keyUp])
        #expect(controlTab.allSatisfy { $0.flags == .maskControl })
        #expect(controlShiftTab.allSatisfy { $0.flags == [.maskControl, .maskShift] })
    }

    @Test func doesNotTreatUnmarkedEventAsSynthetic() throws {
        let physical = try #require(CGEvent(keyboardEventSource: nil, virtualKey: ShortcutKey.tab.keyCode, keyDown: true))

        #expect(!GestureActionExecutor.isSyntheticKeyboardEvent(physical))
    }

    @Test func resolvesOnlyOneRunningTargetByBundleOrAppPath() {
        let applications = [
            RunningTargetApplication(
                processIdentifier: 10, bundleIdentifier: "com.example.Editor", bundlePath: "/Applications/Editor.app"),
            RunningTargetApplication(
                processIdentifier: 11, bundleIdentifier: "com.example.Other", bundlePath: "/Applications/Other.app"),
        ]

        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "com.example.Editor", applications: applications)?.processIdentifier == 10)
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "/Applications/Editor.app/", applications: applications)?.processIdentifier == 10)
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "com.example.Missing", applications: applications) == nil)
    }

    @Test func rejectsAmbiguousTargetWithoutGlobalFallback() {
        let applications = [
            RunningTargetApplication(
                processIdentifier: 10, bundleIdentifier: "com.example.Editor", bundlePath: "/Applications/Editor.app"),
            RunningTargetApplication(
                processIdentifier: 11, bundleIdentifier: "com.example.Editor", bundlePath: "/Volumes/Other/Editor.app"),
        ]

        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "com.example.Editor", applications: applications) == nil)
    }

    @Test func resolvesTheActiveApplicationOnlyWhenItIsStillRunning() {
        let active = RunningTargetApplication(
            processIdentifier: 10,
            bundleIdentifier: "com.example.Editor",
            bundlePath: "/Applications/Editor.app")
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "active app", applications: [active], activeApplication: active) == active)

        let stopped = RunningTargetApplication(
            processIdentifier: 0,
            bundleIdentifier: "com.example.Editor",
            bundlePath: "/Applications/Editor.app")
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "active app", applications: [active], activeApplication: stopped) == nil)
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "activeapp", applications: [active], activeApplication: active) == nil)
    }

    @Test func targetedShortcutKeepsItsDestinationAndRoundTrips() throws {
        let action = GestureAction.targetedShortcut([.command, .keyT], target: "com.example.Editor", activate: true)
        #expect(action.displayName.contains("com.example.Editor"))
        let data = try JSONEncoder().encode(action)
        #expect(try JSONDecoder().decode(GestureAction.self, from: data) == action)
    }

    @Test func supportsExtendedPhysicalKeyCodesRoundTrip() {
        let keys: [ShortcutKey] = [
            .eisu, .kana, .yen, .underscore, .numpadComma, .numpadEnter,
            .f13, .f14, .f15, .f16, .f17, .f18, .f19, .f20,
        ]
        #expect(keys.allSatisfy { ShortcutKey(keyCode: $0.keyCode) == $0 })
    }

    @Test func commandTabReleasesSyntheticCommandWhenNotPhysicallyHeld() {
        let forward = GestureActionExecutor.keyboardShortcutEvents(for: [.command, .tab], activeModifiers: [])
        #expect(forward.map(\.type) == [.keyDown, .keyUp, .flagsChanged])
        #expect(forward.allSatisfy(GestureActionExecutor.isSyntheticKeyboardEvent))
        #expect(forward[0].flags == .maskCommand)
        #expect(forward[1].flags == .maskCommand)
        #expect(forward[2].getIntegerValueField(.keyboardEventKeycode) == ShortcutKey.command.keyCode)
        #expect(forward[2].flags == [])

        let backward = GestureActionExecutor.keyboardShortcutEvents(for: [.command, .shift, .tab], activeModifiers: [])
        #expect(backward.map(\.type) == [.keyDown, .keyUp, .flagsChanged])
        #expect(backward[0].flags == [.maskCommand, .maskShift])
        #expect(backward[1].flags == [.maskCommand, .maskShift])
        #expect(backward[2].flags == [])

        let keptShift = GestureActionExecutor.keyboardShortcutEvents(for: [.command, .tab], activeModifiers: .maskShift)
        #expect(keptShift.map(\.type) == [.keyDown, .keyUp, .flagsChanged])
        #expect(keptShift[2].flags == .maskShift)

        let physicallyHeldCommand = GestureActionExecutor.keyboardShortcutEvents(
            for: [.command, .tab],
            activeModifiers: .maskCommand)
        #expect(physicallyHeldCommand.map(\.type) == [.keyDown, .keyUp])
    }
}
