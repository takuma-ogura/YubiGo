import Testing

@testable import YubiGoCore

@Suite struct GestureRuleEditingTests {
    @Test func keepsNonKeyboardActionUntilShortcutIsRecorded() {
        let action = GestureAction.mouseClick(.right)
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight, action: action)

        let edited = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: rule.gesture,
            shortcut: [],
            requiredModifiers: [])

        #expect(edited.action == action)
    }

    @Test func replacesActionOnlyAfterShortcutRecording() {
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight, action: .mouseClick(.right))

        let edited = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: rule.gesture,
            shortcut: [.command, .keyT],
            requiredModifiers: [])

        #expect(edited.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func preservesTouchDeviceWhenEditingShortcut() {
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .oneFingerTap, action: .keyboardShortcut([.keyT]),
            touchDevice: .magicMouse)

        let edited = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: rule.gesture,
            shortcut: [.command, .keyT],
            requiredModifiers: [])

        #expect(edited.touchDevice == .magicMouse)
    }

    @Test func mapsScrollGesturesToDevicesAndClearsStaleDeviceOnChange() {
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight, action: .keyboardShortcut([.keyT]), touchDevice: .magicMouse)

        let trackpad = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: .trackpadScrollUp,
            shortcut: [.keyT],
            requiredModifiers: [.command])
        let unrelated = GestureRuleEditor.updated(
            trackpad,
            appName: trackpad.appName,
            bundleID: trackpad.appBundleID,
            gesture: .tipTapRight,
            shortcut: [.keyT],
            requiredModifiers: [])

        #expect(trackpad.touchDevice == .trackpad)
        #expect(unrelated.touchDevice == nil)
        #expect(GestureRuleEditor.touchDevice(for: .magicMouseScrollDown) == .magicMouse)
    }

    @Test func requiresModifierForScrollGesturesOnly() {
        #expect(GestureRuleEditor.requiresModifier(for: .trackpadScrollDown, modifiers: []))
        #expect(!GestureRuleEditor.requiresModifier(for: .trackpadScrollDown, modifiers: [.shift]))
        #expect(!GestureRuleEditor.requiresModifier(for: .tipTapRight, modifiers: []))
    }

    @Test func preservesTargetWhenEditingTargetedShortcut() {
        let action = GestureAction.targetedShortcut(
            [.keyT], target: "/Applications/Safari.app", activate: true)
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight, action: action)

        let edited = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: rule.gesture,
            shortcut: [.command, .keyW],
            requiredModifiers: [])

        #expect(
            edited.action
                == .targetedShortcut(
                    [.command, .keyW], target: "/Applications/Safari.app", activate: true))
    }

    @Test func clearsGestureSpecificConfigurationWhenGestureChanges() {
        let rule = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .normalMouseClick,
            action: .keyboardShortcut([.keyT]),
            configuration: .init(mouseButtonNumber: 4))

        let edited = GestureRuleEditor.updated(
            rule,
            appName: rule.appName,
            bundleID: rule.appBundleID,
            gesture: .tipTapRight,
            shortcut: [.keyT],
            requiredModifiers: [.command])

        #expect(edited.configuration == nil)
        #expect(edited.requiredModifiers == [.command])
    }

    @Test func detectsDuplicateTriggerWithoutMatchingRuleID() {
        let existing = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.keyT]),
            requiredModifiers: [.command])
        let profile = GestureProfile(rules: [existing])

        #expect(GestureRuleEditor.isDuplicate(in: profile, existing, excluding: existing.id) == false)
        #expect(
            GestureRuleEditor.isDuplicate(
                in: profile,
                GestureRule(
                    appName: existing.appName,
                    appBundleID: existing.appBundleID,
                    gesture: existing.gesture,
                    action: existing.action,
                    configuration: existing.configuration,
                    requiredModifiers: existing.requiredModifiers),
                excluding: nil))
    }

    @Test func treatsLegacyDeviceAsTrackpadButKeepsMagicMouseSeparate() {
        let legacy = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight, action: .keyboardShortcut([.keyT]))
        let trackpad = GestureRule(
            appName: legacy.appName, appBundleID: legacy.appBundleID,
            gesture: legacy.gesture, action: .keyboardShortcut([.keyW]), touchDevice: .trackpad)
        var mouse = trackpad
        mouse.touchDevice = .magicMouse
        let profile = GestureProfile(rules: [legacy])
        #expect(GestureRuleEditor.isDuplicate(in: profile, trackpad, excluding: nil))
        #expect(GestureRuleEditor.isDuplicate(in: GestureProfile(rules: [trackpad]), legacy, excluding: nil))
        #expect(!GestureRuleEditor.isDuplicate(in: profile, mouse, excluding: nil))
        #expect(!GestureRuleEditor.isDuplicate(in: profile, trackpad, excluding: legacy.id))
    }

    @Test func ignoresRecognitionThresholdsButKeepsInputConditionsForDuplicates() {
        let existing = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .normalMouseClick,
            action: .keyboardShortcut([.keyT]),
            configuration: .init(
                longTouchDuration: 0.4,
                circleCompletion: 0.7,
                mouseButtonNumber: 2))
        let profile = GestureProfile(rules: [existing])
        let sameInput = GestureRule(
            appName: existing.appName,
            appBundleID: existing.appBundleID,
            gesture: existing.gesture,
            action: existing.action,
            configuration: .init(
                longTouchDuration: 1.2,
                circleCompletion: 0.9,
                mouseButtonNumber: 2))
        let otherInput = GestureRule(
            appName: existing.appName,
            appBundleID: existing.appBundleID,
            gesture: existing.gesture,
            action: existing.action,
            configuration: .init(mouseButtonNumber: 3))

        #expect(GestureRuleEditor.isDuplicate(in: profile, sameInput, excluding: nil))
        #expect(!GestureRuleEditor.isDuplicate(in: profile, otherInput, excluding: nil))
    }

    @Test func addsGlobalChoiceWhenProfileHasNoGlobalRule() {
        let choices = GestureRuleEditor.withGlobalChoice(
            [
                GestureAppChoice(name: "Safari", bundle: "com.apple.Safari", count: 1)
            ], title: "ALL APPS")

        #expect(choices.contains(GestureAppChoice(name: "ALL APPS", bundle: "BT.G", count: 0)))
    }
}
