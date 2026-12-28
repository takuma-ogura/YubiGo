import Foundation
import Testing
@testable import YubiGoCore
import CoreGraphics

@Suite struct EventTapServiceTests {
    @Test func cursorSpeedAppliesOnlyToTrackpad() {
        // 実測: 内蔵トラックパッドの移動イベントは subtype 3 (touch)、外部マウスは 0
        #expect(EventTapService.isTrackpadPointerEvent(subtype: 3))
        #expect(!EventTapService.isTrackpadPointerEvent(subtype: 0))
    }

    @Test func syntheticMouseEventsAreMarkedForEventTapPassthrough() throws {
        let event = try #require(
            CGEvent(
                mouseEventSource: nil,
                mouseType: .leftMouseDown,
                mouseCursorPosition: .zero,
                mouseButton: .left))
        #expect(!GestureActionExecutor.isSyntheticMouseEvent(event))
        GestureActionExecutor.markSyntheticMouseEvent(event)
        #expect(GestureActionExecutor.isSyntheticMouseEvent(event))
    }

    @Test @MainActor func syncUpdatesGlobals() throws {
        let suite = "EventTapServiceTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let state = AppState(defaults: defaults)
        let speeds = (currentCursorExtra, currentScrollSpeedV, currentScrollSpeedH)
        defer {
            state.flushSpeedSettings()
            defaults.removePersistentDomain(forName: suite)
            (currentCursorExtra, currentScrollSpeedV, currentScrollSpeedH) = speeds
        }
        state.cursorSpeed = 2.50
        state.scrollSpeedV = 1.80
        state.scrollSpeedH = 2.20

        EventTapService.syncFromState(state)

        #expect(currentCursorExtra == 1.50)
        #expect(currentScrollSpeedV == 1.80)
        #expect(currentScrollSpeedH == 2.20)
    }

    @Test func mapsNormalMouseScrollDirection() {
        #expect(EventTapService.normalMouseScrollGesture(deltaX: 0, deltaY: -3) == .normalMouseScrollDown)
        #expect(EventTapService.normalMouseScrollGesture(deltaX: 0, deltaY: 3) == .normalMouseScrollUp)
        #expect(EventTapService.normalMouseScrollGesture(deltaX: -4, deltaY: 1) == .normalMouseScrollLeft)
        #expect(EventTapService.normalMouseScrollGesture(deltaX: 4, deltaY: 1) == .normalMouseScrollRight)
        #expect(EventTapService.normalMouseScrollGesture(deltaX: 0, deltaY: 0) == nil)
    }

    @Test func requiresScopedModifierRuleForTouchScroll() {
        let scoped = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .trackpadScrollUp,
            action: .keyboardShortcut([.command, .keyT]),
            requiredModifiers: [.shift], touchDevice: .trackpad)
        let global = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .trackpadScrollUp,
            action: .keyboardShortcut([.command, .keyW]),
            requiredModifiers: [.shift], touchDevice: .trackpad)
        let noModifier = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .trackpadScrollUp,
            action: .keyboardShortcut([.command, .keyE]),
            touchDevice: .trackpad)
        let profile = GestureProfile(rules: [global, noModifier, scoped])

        #expect(
            EventTapService.touchScrollRule(
                for: .trackpadScrollUp, profile: profile, frontmostBundleID: "com.apple.Safari",
                device: .trackpad, activeModifiers: [.shift]) == scoped)
        #expect(
            EventTapService.touchScrollRule(
                for: .trackpadScrollUp, profile: profile, frontmostBundleID: "com.apple.Safari",
                device: .trackpad, activeModifiers: []) == nil)
        #expect(
            EventTapService.touchScrollRule(
                for: .trackpadScrollUp, profile: profile, frontmostBundleID: "com.other.App",
                device: .trackpad, activeModifiers: [.shift]) == global)
        #expect(
            EventTapService.touchScrollRule(
                for: .trackpadScrollUp, profile: profile, frontmostBundleID: "com.apple.Safari",
                device: .magicMouse, activeModifiers: [.shift]) == nil)
        #expect(
            EventTapService.touchScrollRule(
                for: .trackpadScrollUp, profile: profile, frontmostBundleID: "com.ogura.metal",
                device: .trackpad, activeModifiers: [.shift]) == nil)
    }

    @Test func touchScrollStateRejectsDiscreteMomentumCancelledStaleAndDuplicateInput() {
        let evidence = TouchScrollEvidence(
            device: .trackpad, deltaY: 0.08,
            time: 1.00, bundleID: "com.apple.Safari", sessionID: 3)
        let valid = TouchScrollInput(
            evidence: evidence, eventTime: 1.03,
            isContinuous: true, momentumPhase: 0, scrollPhase: 3,
            nativeDeltaX: 0, nativeDeltaY: 1)
        #expect(EventTapService.shouldDispatchTouchScroll(valid, firedSessionID: nil))
        #expect(!EventTapService.shouldDispatchTouchScroll(valid, firedSessionID: 3))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: false, momentumPhase: 0, scrollPhase: 3),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 1, scrollPhase: 3),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 8),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.20,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 3),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 4),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 3,
                    frontmostBundleID: "com.other.App"),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 3,
                    nativeDeltaX: 1, nativeDeltaY: 0),
                firedSessionID: nil))
        #expect(
            !EventTapService.shouldDispatchTouchScroll(
                TouchScrollInput(
                    evidence: evidence, eventTime: 1.03,
                    isContinuous: true, momentumPhase: 0, scrollPhase: 3,
                    nativeDeltaX: 0, nativeDeltaY: 0),
                firedSessionID: nil))
        #expect(EventTapService.touchScrollGesture(device: .trackpad, deltaY: 1) == .trackpadScrollUp)
        #expect(EventTapService.touchScrollGesture(device: .magicMouse, deltaY: -1) == .magicMouseScrollDown)
        #expect(EventTapService.touchScrollGesture(device: .trackpad, deltaY: 0) == nil)
    }

    @Test func mapsNormalMouseFirstScrollDirection() {
        #expect(EventTapService.normalMouseFirstScrollGesture(deltaX: 0, deltaY: -3, alreadyFired: false) == .normalMouseFirstScrollDown)
        #expect(EventTapService.normalMouseFirstScrollGesture(deltaX: 0, deltaY: 3, alreadyFired: false) == .normalMouseFirstScrollUp)
        #expect(EventTapService.normalMouseFirstScrollGesture(deltaX: -4, deltaY: 1, alreadyFired: false) == .normalMouseFirstScrollLeft)
        #expect(EventTapService.normalMouseFirstScrollGesture(deltaX: 4, deltaY: 1, alreadyFired: false) == .normalMouseFirstScrollRight)
        #expect(EventTapService.normalMouseFirstScrollGesture(deltaX: 0, deltaY: -3, alreadyFired: true) == nil)
    }

    @Test func resetsNormalMouseFirstScrollAfterIdleGap() {
        #expect(EventTapService.normalMouseScrollSequenceHasFired(alreadyFired: true, lastScrollTime: 1.00, currentTime: 1.20) == true)
        #expect(EventTapService.normalMouseScrollSequenceHasFired(alreadyFired: true, lastScrollTime: 1.00, currentTime: 1.50) == false)
        #expect(EventTapService.normalMouseScrollSequenceHasFired(alreadyFired: true, lastScrollTime: nil, currentTime: 1.00) == false)
    }

    @Test func mapsActiveMouseButtonForButtonScrollCombo() {
        #expect(EventTapService.normalMouseScrollButtonNumber(pressedButtons: [:]) == nil)
        #expect(EventTapService.normalMouseScrollButtonNumber(pressedButtons: [1: 10]) == 1)
        #expect(EventTapService.normalMouseScrollButtonNumber(pressedButtons: [2: 8, 1: 10]) == 1)
    }

    @Test func mapsActiveMouseButtonsForButtonCombo() {
        #expect(EventTapService.normalMouseButtonComboNumbers(pressedButtons: [3: 10]) == nil)
        #expect(EventTapService.normalMouseButtonComboNumbers(pressedButtons: [4: 11, 3: 10]) == [3, 4])
    }

    @Test func mapsNormalMouseButtonClickCount() {
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 0, clickCount: 1) == .normalMouseClick)
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 23, clickCount: 2) == .normalMouseDoubleClick)
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 2, clickCount: 3) == .normalMouseTripleClick)
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 4, clickCount: 4) == .normalMouseQuadrupleClick)
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 24, clickCount: 1) == nil)
        #expect(EventTapService.normalMouseButtonGesture(buttonNumber: 0, clickCount: 5) == nil)
    }

    @Test func mapsNormalMouseDragDirection() {
        #expect(EventTapService.normalMouseDragGesture(dx: 0, dy: 30, continuous: false) == .normalMouseDragDown)
        #expect(EventTapService.normalMouseDragGesture(dx: 0, dy: -30, continuous: false) == .normalMouseDragUp)
        #expect(EventTapService.normalMouseDragGesture(dx: -30, dy: 0, continuous: false) == .normalMouseDragLeft)
        #expect(EventTapService.normalMouseDragGesture(dx: 30, dy: 0, continuous: false) == .normalMouseDragRight)
        #expect(EventTapService.normalMouseDragGesture(dx: 30, dy: 0, continuous: true) == .normalMouseDragRightContinuous)
        #expect(EventTapService.normalMouseDragGesture(dx: 3, dy: 0, continuous: false) == nil)
    }

    @Test func mapsNormalMouseReleaseTiming() {
        #expect(EventTapService.normalMouseReleaseGestures(holdDuration: 0.20) == [.normalMouseButtonRelease, .normalMouseButtonQuickRelease])
        #expect(EventTapService.normalMouseReleaseGestures(holdDuration: 0.80) == [.normalMouseButtonRelease, .normalMouseButtonReleaseAfterLongPress])
    }

    @Test func mapsNormalMouseLongPressTiming() {
        #expect(EventTapService.normalMouseLongPressGesture(holdDuration: 0.20, alreadyFired: false) == nil)
        #expect(EventTapService.normalMouseLongPressGesture(holdDuration: 0.50, alreadyFired: false) == .normalMouseLongPress)
        #expect(EventTapService.normalMouseLongPressGesture(holdDuration: 0.80, alreadyFired: true) == nil)
    }

    @Test func dropsUnrepresentableScrollResults() {
        for multiplier in [1e100, -1e100, .greatestFiniteMagnitude] {
            let profile = GestureProfile(scrollModifiers: [
                .init(appName: "Global", appBundleID: "BT.G", modifier: .speed(horizontal: multiplier, vertical: 1))
            ])
            let result = EventTapService.modifiedScrollDelta(deltaX: 5, deltaY: 2, isContinuous: false, time: 1,
                                                            profile: profile, frontmostBundleID: nil, activeModifiers: [])
            #expect(result == nil)
        }
    }

    @Test func appliesMatchingScrollModifiersFromProfile() {
        let profile = GestureProfile(scrollModifiers: [
            ScrollModifierRule(appName: "Global",
                               appBundleID: "BT.G",
                               modifier: .blockHorizontal,
                               requiredModifiers: [.shift]),
        ])

        let inactive = EventTapService.modifiedScrollDelta(deltaX: 5, deltaY: 2,
                                                           isContinuous: false,
                                                           time: 1,
                                                           profile: profile,
                                                           frontmostBundleID: "com.apple.Safari",
                                                           activeModifiers: [])
        let active = EventTapService.modifiedScrollDelta(deltaX: 5, deltaY: 2,
                                                         isContinuous: false,
                                                         time: 1,
                                                         profile: profile,
                                                         frontmostBundleID: "com.apple.Safari",
                                                         activeModifiers: [.shift])

        #expect(inactive?.x == 5)
        #expect(inactive?.y == 2)
        #expect(active?.x == 0)
        #expect(active?.y == 2)
    }

    @Test func mapsKeyboardEventsIncludingModifierFlagsChanged() {
        let keyDown = EventTapService.keyboardInputEvent(type: .keyDown, keyCode: 49, flags: [], time: 1)
        let keyUp = EventTapService.keyboardInputEvent(type: .keyUp, keyCode: 49, flags: [], time: 2)
        let commandDown = EventTapService.keyboardInputEvent(type: .flagsChanged, keyCode: 55, flags: .maskCommand, time: 3)
        let commandUp = EventTapService.keyboardInputEvent(type: .flagsChanged, keyCode: 55, flags: [], time: 4)

        #expect(keyDown == KeyboardInputEvent(key: .space, phase: .down, time: 1))
        #expect(keyUp == KeyboardInputEvent(key: .space, phase: .up, time: 2))
        #expect(commandDown == KeyboardInputEvent(key: .command, phase: .down, time: 3))
        #expect(commandUp == KeyboardInputEvent(key: .command, phase: .up, time: 4))
    }

    @Test func plansKeyboardTriggerExecutionAndConsumption() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .keyboardShortcutTrigger,
                        action: .keyboardShortcut([.command, .keyT]),
                        configuration: GestureConfiguration(keyboardShortcutTrigger: KeyboardShortcutTrigger(keys: [.command, .space]))),
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .keySequence,
                        action: .keyboardShortcut([.command, .keyL]),
                        configuration: GestureConfiguration(keySequenceTrigger: KeySequenceTrigger(keys: [.shift, .shift]))),
        ])
        var keyboardShortcutRecognizer = KeyboardShortcutRecognizer()
        var keySequenceRecognizer = KeySequenceRecognizer()

        let command = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .command, phase: .down, time: 0),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )
        let shortcut = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .space, phase: .down, time: 0.1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )
        _ = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .shift, phase: .down, time: 1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )
        let sequence = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .shift, phase: .down, time: 1.1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )

        #expect(command == nil)
        #expect(shortcut == KeyboardTriggerPlan(action: .keyboardShortcut([.command, .keyT]), consumeOriginalEvent: true))
        #expect(sequence == KeyboardTriggerPlan(action: .keyboardShortcut([.command, .keyL]), consumeOriginalEvent: false))
    }

    @Test func keySequenceFiresOnlyWhenItsLastKeyIsPressed() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global",
                appBundleID: "BT.G",
                gesture: .keySequence,
                action: .keyboardShortcut([.command, .keyL]),
                configuration: GestureConfiguration(keySequenceTrigger: KeySequenceTrigger(keys: [.keyA, .keyB])))
        ])
        var shortcutRecognizer = KeyboardShortcutRecognizer()
        var sequenceRecognizer = KeySequenceRecognizer()

        _ = EventTapService.keyboardTriggerPlan(
            event: .init(key: .keyA, phase: .down, time: 0),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &shortcutRecognizer,
            keySequenceRecognizer: &sequenceRecognizer
        )
        let down = EventTapService.keyboardTriggerPlan(
            event: .init(key: .keyB, phase: .down, time: 0.1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &shortcutRecognizer,
            keySequenceRecognizer: &sequenceRecognizer
        )
        let up = EventTapService.keyboardTriggerPlan(
            event: .init(key: .keyB, phase: .up, time: 0.2),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &shortcutRecognizer,
            keySequenceRecognizer: &sequenceRecognizer
        )

        #expect(down == KeyboardTriggerPlan(action: .keyboardShortcut([.command, .keyL]), consumeOriginalEvent: false))
        #expect(up == nil)
    }

    @Test func keyboardTriggersPreferAppRulesOverGlobalRules() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .keyboardShortcutTrigger,
                        action: .keyboardShortcut([.command, .keyG]),
                        configuration: GestureConfiguration(keyboardShortcutTrigger: KeyboardShortcutTrigger(
                            keys: [.command, .space]
                        ))),
            GestureRule(appName: "Safari",
                        appBundleID: "com.apple.Safari",
                        gesture: .keyboardShortcutTrigger,
                        action: .keyboardShortcut([.command, .keyS]),
                        configuration: GestureConfiguration(keyboardShortcutTrigger: KeyboardShortcutTrigger(
                            keys: [.command, .space]
                        ))),
        ])
        var keyboardShortcutRecognizer = KeyboardShortcutRecognizer()
        var keySequenceRecognizer = KeySequenceRecognizer()

        _ = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .command, phase: .down, time: 0),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )
        let plan = EventTapService.keyboardTriggerPlan(
            event: KeyboardInputEvent(key: .space, phase: .down, time: 0.1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
            keySequenceRecognizer: &keySequenceRecognizer
        )

        #expect(plan == KeyboardTriggerPlan(action: .keyboardShortcut([.command, .keyS]), consumeOriginalEvent: true))
    }

    @Test func plansLowLevelKeyRemapBeforeShortcutHandling() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .keyRemap,
                        action: .keyboardShortcut([.forwardDelete]),
                        configuration: GestureConfiguration(keyRemapTrigger: KeyRemapTrigger(from: .rightShift,
                                                                                              to: .forwardDelete))),
        ])
        let down = EventTapService.keyRemapPlan(
            event: KeyboardInputEvent(key: .rightShift, phase: .down, time: 0),
            profile: profile,
            frontmostBundleID: "com.apple.Safari"
        )
        let up = EventTapService.keyRemapPlan(
            event: KeyboardInputEvent(key: .rightShift, phase: .up, time: 1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari"
        )
        let other = EventTapService.keyRemapPlan(
            event: KeyboardInputEvent(key: .shift, phase: .down, time: 2),
            profile: profile,
            frontmostBundleID: "com.apple.Safari"
        )

        #expect(down == KeyRemapPlan(key: .forwardDelete, phase: .down))
        #expect(up == KeyRemapPlan(key: .forwardDelete, phase: .up))
        #expect(other == nil)
    }

    @Test func keyRemapsPreferAppRulesOverGlobalRules() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .keyRemap,
                        action: .keyboardShortcut([.keyC]),
                        configuration: GestureConfiguration(keyRemapTrigger: KeyRemapTrigger(from: .keyA, to: .keyC))),
            GestureRule(appName: "Safari",
                        appBundleID: "com.apple.Safari",
                        gesture: .keyRemap,
                        action: .keyboardShortcut([.keyB]),
                        configuration: GestureConfiguration(keyRemapTrigger: KeyRemapTrigger(from: .keyA, to: .keyB))),
        ])

        let plan = EventTapService.keyRemapPlan(
            event: KeyboardInputEvent(key: .keyA, phase: .down, time: 0),
            profile: profile,
            frontmostBundleID: "com.apple.Safari"
        )

        #expect(plan == KeyRemapPlan(key: .keyB, phase: .down))
    }

    @Test func plansScreenPointerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .mouseToTopLeftCorner,
                        action: .keyboardShortcut([.command, .keyT]),
                        configuration: GestureConfiguration(screenPointerTrigger: ScreenPointerTrigger(
                            target: .topLeftCorner,
                            phase: .enter
                        ))),
        ])
        var recognizer = ScreenPointerRecognizer()
        let frame = CGRect(x: 0, y: 0, width: 1000, height: 800)

        let outside = EventTapService.screenPointerAction(location: CGPoint(x: 20, y: 20),
                                                          screenFrame: frame,
                                                          time: 0,
                                                          isDragging: false,
                                                          profile: profile,
                                                          frontmostBundleID: "com.apple.Safari",
                                                          recognizer: &recognizer)
        let inside = EventTapService.screenPointerAction(location: CGPoint(x: 2, y: 2),
                                                         screenFrame: frame,
                                                         time: 0.1,
                                                         isDragging: false,
                                                         profile: profile,
                                                         frontmostBundleID: "com.apple.Safari",
                                                         recognizer: &recognizer)

        #expect(outside == nil)
        #expect(inside == .keyboardShortcut([.command, .keyT]))
    }

    @Test func plansWindowPointerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .leftClickRedWindowButton,
                        action: .keyboardShortcut([.command, .keyW]),
                        configuration: GestureConfiguration(windowPointerTrigger: WindowPointerTrigger(
                            target: .redWindowButton,
                            click: .left
                        ))),
        ])

        let action = EventTapService.windowPointerAction(target: .redWindowButton,
                                                         buttonNumber: 0,
                                                         clickCount: 1,
                                                         profile: profile,
                                                         frontmostBundleID: "com.apple.Safari")
        let mismatch = EventTapService.windowPointerAction(target: .redWindowButton,
                                                           buttonNumber: 1,
                                                           clickCount: 1,
                                                           profile: profile,
                                                           frontmostBundleID: "com.apple.Safari")

        #expect(action == .keyboardShortcut([.command, .keyW]))
        #expect(mismatch == nil)
    }

    @Test func plansNotchPointerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .clickNotch,
                        action: .keyboardShortcut([.command, .keyN]),
                        configuration: GestureConfiguration(notchPointerTrigger: NotchPointerTrigger(kind: .click))),
        ])

        let action = EventTapService.notchPointerAction(location: CGPoint(x: 500, y: 10),
                                                        notchRect: CGRect(x: 450, y: 0, width: 100, height: 32),
                                                        menuBarRect: CGRect(x: 0, y: 0, width: 1000, height: 32),
                                                        buttonNumber: 0,
                                                        clickCount: 1,
                                                        profile: profile,
                                                        frontmostBundleID: "com.apple.Safari",
                                                        recognizer: nil)
        let mismatch = EventTapService.notchPointerAction(location: CGPoint(x: 300, y: 10),
                                                          notchRect: CGRect(x: 450, y: 0, width: 100, height: 32),
                                                          menuBarRect: CGRect(x: 0, y: 0, width: 1000, height: 32),
                                                          buttonNumber: 0,
                                                          clickCount: 1,
                                                          profile: profile,
                                                          frontmostBundleID: "com.apple.Safari",
                                                          recognizer: nil)

        #expect(action == .keyboardShortcut([.command, .keyN]))
        #expect(mismatch == nil)
    }

    @Test func plansBatteryActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .batteryBelow,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(batteryTrigger: BatteryTrigger(kind: .below, threshold: 20))),
        ])
        var recognizer = BatteryRecognizer()
        let first = EventTapService.batteryAction(state: BatteryState(percent: 25, isACPowered: false),
                                                  profile: profile,
                                                  frontmostBundleID: "com.apple.Safari",
                                                  recognizer: &recognizer)
        let crossed = EventTapService.batteryAction(state: BatteryState(percent: 19, isACPowered: false),
                                                    profile: profile,
                                                    frontmostBundleID: "com.apple.Safari",
                                                    recognizer: &recognizer)

        #expect(first == nil)
        #expect(crossed == .keyboardShortcut([.command, .keyB]))
    }

    @Test func plansWiFiActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .wifiDidConnect,
                        action: .keyboardShortcut([.command, .keyW]),
                        configuration: GestureConfiguration(wifiTrigger: WiFiTrigger(kind: .connected, ssid: "Studio"))),
        ])
        var recognizer = WiFiRecognizer()
        let first = EventTapService.wifiAction(state: WiFiState(ssid: nil),
                                               profile: profile,
                                               frontmostBundleID: "com.apple.Safari",
                                               recognizer: &recognizer)
        let connected = EventTapService.wifiAction(state: WiFiState(ssid: "Studio"),
                                                   profile: profile,
                                                   frontmostBundleID: "com.apple.Safari",
                                                   recognizer: &recognizer)

        #expect(first == nil)
        #expect(connected == .keyboardShortcut([.command, .keyW]))
    }

    @Test func plansApplicationEventActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Safari",
                        appBundleID: "com.apple.Safari",
                        gesture: .appDidActivate,
                        action: .keyboardShortcut([.command, .keyA]),
                        configuration: GestureConfiguration(applicationEventTrigger: ApplicationEventTrigger(
                            kind: .appDidActivate,
                            appPath: "/Applications/Safari.app"
                        ))),
        ])
        let matching = EventTapService.applicationEventAction(
            event: ApplicationEvent(kind: .appDidActivate,
                                    appPath: "/Applications/Safari.app",
                                    bundleIdentifier: "com.apple.Safari"),
            profile: profile,
            frontmostBundleID: nil,
            recognizer: ApplicationEventRecognizer()
        )
        let mismatch = EventTapService.applicationEventAction(
            event: ApplicationEvent(kind: .appDidActivate,
                                    appPath: "/Applications/Firefox.app",
                                    bundleIdentifier: "org.mozilla.firefox"),
            profile: profile,
            frontmostBundleID: nil,
            recognizer: ApplicationEventRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyA]))
        #expect(mismatch == nil)
    }

    @Test func plansSystemEventActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .beforeMacGoesToSleep,
                        action: .keyboardShortcut([.command, .keyS]),
                        configuration: GestureConfiguration(systemEventTrigger: SystemEventTrigger(
                            kind: .beforeMacGoesToSleep
                        ))),
        ])

        let matching = EventTapService.systemEventAction(
            event: SystemEvent(kind: .beforeMacGoesToSleep),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SystemEventRecognizer()
        )
        let mismatch = EventTapService.systemEventAction(
            event: SystemEvent(kind: .afterMacWakesFromSleep),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SystemEventRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyS]))
        #expect(mismatch == nil)
    }

    @Test func plansDisplayActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .screenDidConnect,
                        action: .keyboardShortcut([.command, .keyD]),
                        configuration: GestureConfiguration(displayTrigger: DisplayTrigger(
                            kind: .connected,
                            namePattern: "Studio.*"
                        ))),
        ])
        let matching = EventTapService.displayAction(
            event: DisplayEvent(kind: .connected, display: DisplayInfo(id: 2, name: "Studio Display")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DisplayRecognizer()
        )
        let mismatch = EventTapService.displayAction(
            event: DisplayEvent(kind: .connected, display: DisplayInfo(id: 3, name: "Projector")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DisplayRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyD]))
        #expect(mismatch == nil)
    }

    @Test func plansUSBDeviceActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .usbDeviceDidConnect,
                        action: .keyboardShortcut([.command, .keyU]),
                        configuration: GestureConfiguration(usbDeviceTrigger: USBDeviceTrigger(
                            kind: .connected,
                            namePattern: "YubiKey.*",
                            vendorID: 0x1050
                        ))),
        ])

        let matching = EventTapService.usbDeviceAction(
            event: USBDeviceEvent(kind: .connected,
                                  device: USBDeviceInfo(name: "YubiKey 5C", vendorID: 0x1050)),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: USBDeviceRecognizer()
        )
        let mismatch = EventTapService.usbDeviceAction(
            event: USBDeviceEvent(kind: .connected,
                                  device: USBDeviceInfo(name: "USB Receiver", vendorID: 0x046D)),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: USBDeviceRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyU]))
        #expect(mismatch == nil)
    }

    @Test func plansBluetoothDeviceActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .bluetoothDeviceDidConnect,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(bluetoothDeviceTrigger: BluetoothDeviceTrigger(
                            kind: .connected,
                            namePattern: "Magic.*",
                            vendorID: 76
                        ))),
        ])

        let matching = EventTapService.bluetoothDeviceAction(
            event: BluetoothDeviceEvent(kind: .connected,
                                        device: BluetoothDeviceInfo(name: "Magic Trackpad", vendorID: 76)),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BluetoothDeviceRecognizer()
        )
        let mismatch = EventTapService.bluetoothDeviceAction(
            event: BluetoothDeviceEvent(kind: .connected,
                                        device: BluetoothDeviceInfo(name: "Keyboard", vendorID: 76)),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BluetoothDeviceRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyB]))
        #expect(mismatch == nil)
    }

    @Test func plansBLEProximityActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .bluetoothLEDeviceCameClose,
                        action: .keyboardShortcut([.command, .keyL]),
                        configuration: GestureConfiguration(bleProximityTrigger: BLEProximityTrigger(
                            kind: .comeClose,
                            identifier: "beacon-1",
                            namePattern: "Beacon.*"
                        ))),
        ])

        let matching = EventTapService.bleProximityAction(
            event: BLEProximityEvent(kind: .comeClose,
                                     device: BLEProximityDevice(identifier: "beacon-1", name: "Beacon A")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BLEProximityRecognizer()
        )
        let mismatch = EventTapService.bleProximityAction(
            event: BLEProximityEvent(kind: .comeClose,
                                     device: BLEProximityDevice(identifier: "beacon-2", name: "Beacon A")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BLEProximityRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyL]))
        #expect(mismatch == nil)
    }

    @Test func plansDistributedNotificationActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .receivedDistributedNotification,
                        action: .keyboardShortcut([.command, .keyN]),
                        configuration: GestureConfiguration(distributedNotificationTrigger: DistributedNotificationTrigger(
                            name: "com.example.changed"
                        ))),
        ])

        let matching = EventTapService.distributedNotificationAction(
            event: DistributedNotificationEvent(name: "com.example.changed"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DistributedNotificationRecognizer()
        )
        let mismatch = EventTapService.distributedNotificationAction(
            event: DistributedNotificationEvent(name: "com.example.other"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DistributedNotificationRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyN]))
        #expect(mismatch == nil)
    }

    @Test func plansFileChangeActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .fileDidChange,
                        action: .keyboardShortcut([.command, .keyF]),
                        configuration: GestureConfiguration(fileChangeTrigger: FileChangeTrigger(
                            paths: ["/Users/me/Documents"],
                            kind: .fileModified
                        ))),
        ])

        let matching = EventTapService.fileChangeAction(
            event: FileChangeEvent(kind: .fileModified, path: "/Users/me/Documents/report.txt"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: FileChangeRecognizer()
        )
        let mismatch = EventTapService.fileChangeAction(
            event: FileChangeEvent(kind: .fileRemoved, path: "/Users/me/Documents/report.txt"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: FileChangeRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyF]))
        #expect(mismatch == nil)
    }

    @Test func plansInputSourceActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .inputSourceChanged,
                        action: .keyboardShortcut([.command, .space]),
                        configuration: GestureConfiguration(inputSourceTrigger: InputSourceTrigger(name: "ABC"))),
        ])

        let matching = EventTapService.inputSourceAction(
            event: InputSourceEvent(name: "ABC", identifier: "com.apple.keylayout.ABC"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: InputSourceRecognizer()
        )
        let mismatch = EventTapService.inputSourceAction(
            event: InputSourceEvent(name: "Japanese - Romaji",
                                    identifier: "com.apple.inputmethod.Kotoeri.RomajiTyping.Japanese"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: InputSourceRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .space]))
        #expect(mismatch == nil)
    }

    @Test func plansDidOpenURLActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .didOpenURL,
                        action: .keyboardShortcut([.command, .keyL]),
                        configuration: GestureConfiguration(didOpenURLTrigger: DidOpenURLTrigger(
                            pattern: "https://*.example.com/*"
                        ))),
        ])

        let matching = EventTapService.didOpenURLAction(
            event: DidOpenURLEvent(url: "https://docs.example.com/a"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DidOpenURLRecognizer()
        )
        let mismatch = EventTapService.didOpenURLAction(
            event: DidOpenURLEvent(url: "https://other.test"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DidOpenURLRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyL]))
        #expect(mismatch == nil)
    }

    @Test func plansDataTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .clipboardContentsChanged,
                        action: .keyboardShortcut([.command, .keyC]),
                        configuration: GestureConfiguration(dataTrigger: DataTrigger(kind: .clipboardContentsChanged))),
        ])

        let matching = EventTapService.dataTriggerAction(
            event: DataTriggerEvent(kind: .clipboardContentsChanged, text: "hello"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DataTriggerRecognizer()
        )
        let mismatch = EventTapService.dataTriggerAction(
            event: DataTriggerEvent(kind: .textSelectionDidChange, text: "hello"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DataTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyC]))
        #expect(mismatch == nil)
    }

    @Test func plansVariableTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .variableValueChanged,
                        action: .keyboardShortcut([.command, .keyV]),
                        configuration: GestureConfiguration(variableTrigger: VariableTrigger(
                            kind: .variableValueChanged,
                            name: "mode"
                        ))),
        ])

        let matching = EventTapService.variableTriggerAction(
            event: VariableTriggerEvent(kind: .variableValueChanged, name: "mode", value: "dark"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: VariableTriggerRecognizer()
        )
        let mismatch = EventTapService.variableTriggerAction(
            event: VariableTriggerEvent(kind: .variableValueChanged, name: "other", value: "dark"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: VariableTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyV]))
        #expect(mismatch == nil)
    }

    @Test func plansAudioDeviceActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .audioOutputChanged,
                        action: .keyboardShortcut([.command, .keyA]),
                        configuration: GestureConfiguration(audioDeviceTrigger: AudioDeviceTrigger(
                            kind: .outputChanged
                        ))),
        ])

        let matching = EventTapService.audioDeviceAction(
            event: AudioDeviceEvent(kind: .outputChanged, previousDeviceID: 1, currentDeviceID: 2),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: AudioDeviceRecognizer()
        )
        let mismatch = EventTapService.audioDeviceAction(
            event: AudioDeviceEvent(kind: .inputChanged, previousDeviceID: 3, currentDeviceID: 4),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: AudioDeviceRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyA]))
        #expect(mismatch == nil)
    }

    @Test func plansPowerModeActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .powerModeDidChange,
                        action: .keyboardShortcut([.command, .keyP]),
                        configuration: GestureConfiguration(powerModeTrigger: PowerModeTrigger(mode: .lowPower))),
        ])

        let matching = EventTapService.powerModeAction(
            event: PowerModeEvent(mode: .lowPower),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: PowerModeRecognizer()
        )
        let mismatch = EventTapService.powerModeAction(
            event: PowerModeEvent(mode: .highPower),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: PowerModeRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyP]))
        #expect(mismatch == nil)
    }

    @Test func plansNotificationTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .userNotificationDidShow,
                        action: .keyboardShortcut([.command, .keyN]),
                        configuration: GestureConfiguration(notificationTrigger: NotificationTrigger(
                            kind: .userNotificationDidShow
                        ))),
        ])

        let matching = EventTapService.notificationTriggerAction(
            event: NotificationTriggerEvent(kind: .userNotificationDidShow),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: NotificationTriggerRecognizer()
        )
        let mismatch = EventTapService.notificationTriggerAction(
            event: NotificationTriggerEvent(kind: .workspaceNotification),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: NotificationTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyN]))
        #expect(mismatch == nil)
    }

    @Test func plansScriptConditionTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .scriptOutputChanged,
                        action: .keyboardShortcut([.command, .keyS]),
                        configuration: GestureConfiguration(scriptConditionTrigger: ScriptConditionTrigger(
                            kind: .scriptOutputChanged,
                            script: "Application('System Events').processes.length",
                            checkInterval: 1,
                            triggerForInitialValue: true
                        ))),
        ])

        var recognizer = ScriptConditionTriggerRecognizer()
        let matching = EventTapService.scriptConditionTriggerAction(
            event: ScriptConditionTriggerEvent(kind: .scriptOutputChanged, value: "42"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: &recognizer
        )
        let unchanged = EventTapService.scriptConditionTriggerAction(
            event: ScriptConditionTriggerEvent(kind: .scriptOutputChanged, value: "42"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: &recognizer
        )

        #expect(matching == .keyboardShortcut([.command, .keyS]))
        #expect(unchanged == nil)
    }

    @Test func plansDateTimeTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .dateTimeBased,
                        action: .keyboardShortcut([.command, .keyD]),
                        configuration: GestureConfiguration(dateTimeTrigger: DateTimeTrigger(
                            hour: [10],
                            minute: [0],
                            second: [0]
                        ))),
        ])

        var recognizer = DateTimeTriggerRecognizer()
        let matching = EventTapService.dateTimeTriggerAction(
            event: DateTimeTriggerEvent(date: eventTapDate("2026-05-26T10:00:00Z")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            calendar: eventTapUTCCalendar,
            recognizer: &recognizer
        )
        let duplicate = EventTapService.dateTimeTriggerAction(
            event: DateTimeTriggerEvent(date: eventTapDate("2026-05-26T10:00:00Z")),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            calendar: eventTapUTCCalendar,
            recognizer: &recognizer
        )

        #expect(matching == .keyboardShortcut([.command, .keyD]))
        #expect(duplicate == nil)
    }

    @Test func plansMachineTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .launchOnMachine,
                        action: .keyboardShortcut([.command, .keyM]),
                        configuration: GestureConfiguration(machineTrigger: MachineTrigger(
                            serialNumber: "C02TEST12345"
                        ))),
        ])

        let matching = EventTapService.machineTriggerAction(
            event: MachineTriggerEvent(serialNumber: "C02TEST12345"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: MachineTriggerRecognizer()
        )
        let mismatch = EventTapService.machineTriggerAction(
            event: MachineTriggerEvent(serialNumber: "OTHER"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: MachineTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyM]))
        #expect(mismatch == nil)
    }

    @Test func plansConditionalActivationTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .conditionalActivationGroupActivated,
                        action: .keyboardShortcut([.command, .keyG]),
                        configuration: GestureConfiguration(conditionalActivationTrigger: ConditionalActivationTrigger(
                            kind: .activated,
                            name: "Work"
                        ))),
        ])

        let matching = EventTapService.conditionalActivationTriggerAction(
            event: ConditionalActivationTriggerEvent(kind: .activated, name: "Work"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: ConditionalActivationTriggerRecognizer()
        )
        let mismatch = EventTapService.conditionalActivationTriggerAction(
            event: ConditionalActivationTriggerEvent(kind: .deactivated, name: "Work"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: ConditionalActivationTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyG]))
        #expect(mismatch == nil)
    }

    @Test func plansBTTMobileTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .bttMobileAppDidConnect,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(bttMobileTrigger: BTTMobileTrigger(
                            kind: .connected,
                            deviceName: "iPad"
                        ))),
        ])

        let matching = EventTapService.bttMobileTriggerAction(
            event: BTTMobileTriggerEvent(kind: .connected, deviceName: "iPad"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BTTMobileTriggerRecognizer()
        )
        let mismatch = EventTapService.bttMobileTriggerAction(
            event: BTTMobileTriggerEvent(kind: .disconnected, deviceName: "iPad"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: BTTMobileTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyB]))
        #expect(mismatch == nil)
    }

    @Test func plansDockIconTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .dockIcon,
                        action: .keyboardShortcut([.command, .keyD]),
                        configuration: GestureConfiguration(dockIconTrigger: DockIconTrigger())),
        ])

        let matching = EventTapService.dockIconTriggerAction(
            event: DockIconTriggerEvent(),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: DockIconTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyD]))
    }

    @Test func plansFinderContextMenuTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .finderContextMenu,
                        action: .keyboardShortcut([.command, .keyF]),
                        configuration: GestureConfiguration(finderContextMenuTrigger: FinderContextMenuTrigger(
                            triggeredUUID: "menu-1"
                        ))),
        ])

        let matching = EventTapService.finderContextMenuTriggerAction(
            event: FinderContextMenuTriggerEvent(targetPath: "/tmp",
                                                 selectedItemPaths: [],
                                                 triggeredUUID: "menu-1"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: FinderContextMenuTriggerRecognizer()
        )
        let mismatch = EventTapService.finderContextMenuTriggerAction(
            event: FinderContextMenuTriggerEvent(targetPath: "/tmp",
                                                 selectedItemPaths: [],
                                                 triggeredUUID: "menu-2"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: FinderContextMenuTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyF]))
        #expect(mismatch == nil)
    }

    @Test func plansInputTextTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .inputTextReceived,
                        action: .keyboardShortcut([.command, .keyI]),
                        configuration: GestureConfiguration(inputTextTrigger: InputTextTrigger())),
        ])

        let matching = EventTapService.inputTextTriggerAction(
            event: InputTextTriggerEvent(text: "run"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: InputTextTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyI]))
    }

    @Test func plansLogitechCraftCrownActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .logitechCraftCrownRotateLeftSmooth,
                        action: .keyboardShortcut([.command, .leftArrow]),
                        configuration: GestureConfiguration(logitechCraftCrownTrigger: LogitechCraftCrownTrigger(
                            phase: .rotateLeftSmooth
                        ))),
        ])

        let matching = EventTapService.logitechCraftCrownAction(
            event: LogitechCraftCrownEvent(phase: .rotateLeftSmooth, ticks: 1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: LogitechCraftCrownRecognizer()
        )
        let mismatch = EventTapService.logitechCraftCrownAction(
            event: LogitechCraftCrownEvent(phase: .rotateRightSmooth, ticks: 1),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: LogitechCraftCrownRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .leftArrow]))
        #expect(mismatch == nil)
    }

    @Test func plansTriggerPluginActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .triggerPlugin,
                        action: .keyboardShortcut([.command, .keyP]),
                        configuration: GestureConfiguration(triggerPlugin: TriggerPluginTrigger(
                            pluginIdentifier: "com.example.watch"
                        ))),
        ])

        let matching = EventTapService.triggerPluginAction(
            event: TriggerPluginEvent(pluginIdentifier: "com.example.watch", context: [:]),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: TriggerPluginRecognizer()
        )
        let mismatch = EventTapService.triggerPluginAction(
            event: TriggerPluginEvent(pluginIdentifier: "com.example.other", context: [:]),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: TriggerPluginRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyP]))
        #expect(mismatch == nil)
    }

    @Test func plansAITriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .customAIAgent,
                        action: .keyboardShortcut([.command, .keyA]),
                        configuration: GestureConfiguration(aiTrigger: AITrigger(kind: .customAgent, name: "Writer"))),
        ])

        let matching = EventTapService.aiTriggerAction(
            event: AITriggerEvent(kind: .customAgent, name: "Writer"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: AITriggerRecognizer()
        )
        let mismatch = EventTapService.aiTriggerAction(
            event: AITriggerEvent(kind: .customAgent, name: "Researcher"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: AITriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyA]))
        #expect(mismatch == nil)
    }

    @Test func plansNamedTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .reusableNamedTrigger,
                        action: .keyboardShortcut([.command, .keyN]),
                        configuration: GestureConfiguration(namedTrigger: NamedTrigger(
                            kind: .reusableNamedTrigger,
                            name: "quick_note"
                        ))),
        ])

        let matching = EventTapService.namedTriggerAction(
            event: NamedTriggerEvent(kind: .reusableNamedTrigger, name: "quick_note"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: NamedTriggerRecognizer()
        )
        let mismatch = EventTapService.namedTriggerAction(
            event: NamedTriggerEvent(kind: .reusableNamedTrigger, name: "other"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: NamedTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyN]))
        #expect(mismatch == nil)
    }

    @Test func plansMenuBarIconTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .menuBarIconAppleScript,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(menuBarIconTrigger: MenuBarIconTrigger(
                            kind: .appleScript,
                            name: "Status"
                        ))),
        ])

        let matching = EventTapService.menuBarIconTriggerAction(
            event: MenuBarIconTriggerEvent(kind: .appleScript, name: "Status"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: MenuBarIconTriggerRecognizer()
        )
        let mismatch = EventTapService.menuBarIconTriggerAction(
            event: MenuBarIconTriggerEvent(kind: .appleScript, name: "Other"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: MenuBarIconTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyB]))
        #expect(mismatch == nil)
    }

    @Test func plansSurfaceItemTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .floatingMenuItem,
                        action: .keyboardShortcut([.command, .keyO]),
                        configuration: GestureConfiguration(surfaceItemTrigger: SurfaceItemTrigger(
                            surface: .floatingMenu,
                            uuid: "item-1",
                            name: "Open"
                        ))),
        ])

        let matching = EventTapService.surfaceItemTriggerAction(
            event: SurfaceItemTriggerEvent(surface: .floatingMenu, uuid: "item-1", name: "Open"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SurfaceItemTriggerRecognizer()
        )
        let mismatch = EventTapService.surfaceItemTriggerAction(
            event: SurfaceItemTriggerEvent(surface: .floatingMenu, uuid: "item-2", name: "Open"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SurfaceItemTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyO]))
        #expect(mismatch == nil)
    }

    @Test func plansTouchBarItemTriggerActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .touchBarItem,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(surfaceItemTrigger: SurfaceItemTrigger(
                            surface: .touchBar,
                            uuid: "touch-1",
                            name: "Build"
                        ))),
        ])

        let matching = EventTapService.surfaceItemTriggerAction(
            event: SurfaceItemTriggerEvent(surface: .touchBar, uuid: "touch-1", name: "Build"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SurfaceItemTriggerRecognizer()
        )
        let mismatch = EventTapService.surfaceItemTriggerAction(
            event: SurfaceItemTriggerEvent(surface: .touchBar, uuid: "touch-2", name: "Build"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: SurfaceItemTriggerRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyB]))
        #expect(mismatch == nil)
    }

    @Test func plansStreamDeckActions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .streamDeckButton,
                        action: .keyboardShortcut([.command, .keyB]),
                        configuration: GestureConfiguration(streamDeckTrigger: StreamDeckTrigger(
                            gesture: .streamDeckButton,
                            phase: .longPress,
                            uuid: "deck-1",
                            name: "Build",
                            deviceSerial: "SN-1"
                        ))),
        ])

        let matching = EventTapService.streamDeckAction(
            event: StreamDeckEvent(input: .button, phase: .longPress, uuid: "deck-1", name: "Build", deviceSerial: "SN-1"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: StreamDeckRecognizer()
        )
        let mismatch = EventTapService.streamDeckAction(
            event: StreamDeckEvent(input: .button, phase: .standard, uuid: "deck-1", name: "Build", deviceSerial: "SN-1"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: StreamDeckRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyB]))
        #expect(mismatch == nil)
    }

    @Test func plansMIDIAction() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .midiTrigger,
                        action: .keyboardShortcut([.command, .keyM]),
                        configuration: GestureConfiguration(midiTrigger: MIDITrigger(
                            command: 159,
                            number: 60,
                            deviceName: "KeyLab*",
                            channel: 1,
                            valueCondition: .greaterThan(63)
                        ))),
        ])
        var recognizer = MIDIRecognizer()

        let matching = EventTapService.midiAction(
            event: MIDIEvent(command: 159, number: 60, value: 100, channel: 1, deviceName: "KeyLab mk3"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: &recognizer
        )
        let mismatch = EventTapService.midiAction(
            event: MIDIEvent(command: 159, number: 60, value: 10, channel: 1, deviceName: "KeyLab mk3"),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: &recognizer
        )

        #expect(matching == .keyboardShortcut([.command, .keyM]))
        #expect(mismatch == nil)
    }

    @Test func plansGenericDeviceAction() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global",
                        appBundleID: "BT.G",
                        gesture: .genericDeviceTrigger,
                        action: .keyboardShortcut([.command, .keyG]),
                        configuration: GestureConfiguration(genericDeviceTrigger: GenericDeviceTrigger(
                            deviceName: "Surface Dial*",
                            command: "rotateRight",
                            requiredValues: ["pressed": "true"]
                        ))),
        ])

        let matching = EventTapService.genericDeviceAction(
            event: GenericDeviceEvent(deviceName: "Surface Dial 2", command: "rotateRight", values: ["pressed": "true"]),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: GenericDeviceRecognizer()
        )
        let mismatch = EventTapService.genericDeviceAction(
            event: GenericDeviceEvent(deviceName: "Surface Dial 2", command: "rotateLeft", values: ["pressed": "true"]),
            profile: profile,
            frontmostBundleID: "com.apple.Safari",
            recognizer: GenericDeviceRecognizer()
        )

        #expect(matching == .keyboardShortcut([.command, .keyG]))
        #expect(mismatch == nil)
    }
}

private let eventTapUTCCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    return calendar
}()

private func eventTapDate(_ value: String) -> Date {
    ISO8601DateFormatter().date(from: value)!
}
