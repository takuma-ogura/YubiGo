import Foundation
import Testing
@testable import YubiGoCore

@Suite(.serialized) struct GestureProfileTests {
    private let key = "gestureProfile.test"
    private let importedKey = "didImportBTTGestures.test"
    private let importerVersionKey = "bttImporterVersion.test"

    init() {
        UserDefaults.standard.removeObject(forKey: key)
        UserDefaults.standard.removeObject(forKey: importedKey)
        UserDefaults.standard.removeObject(forKey: importerVersionKey)
    }

    @Test func storesAndRestoresRules() throws {
        let store = GestureProfileStore(profileKey: key, importedKey: importedKey, importerVersionKey: importerVersionKey)
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Google Chrome",
                        appBundleID: "com.google.Chrome",
                        gesture: .tipTapRight,
                        action: .keyboardShortcut([.command, .keyT]))
        ])

        try store.save(profile)

        #expect(try store.load() == profile)
    }

    @Test func decodesLegacyRulesWithoutNewFields() throws {
        let rule = GestureRule(
            appName: "Safari",
            appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.command, .keyT]))
        let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(GestureProfile(rules: [rule])))
        var object = try #require(encoded as? [String: Any])
        var rules = try #require(object["rules"] as? [[String: Any]])
        rules[0].removeValue(forKey: "requiredModifiers")
        rules[0].removeValue(forKey: "isEnabled")
        object["rules"] = rules

        let decoded = try JSONDecoder().decode(
            GestureProfile.self,
            from: JSONSerialization.data(withJSONObject: object))

        #expect(decoded.rules.first?.requiredModifiers == [])
        #expect(decoded.rules.first?.isEnabled == true)
    }

    @Test func scopesRulesToTheirTouchDeviceAndPreservesLegacyRules() throws {
        let trackpad = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyQ]),
            touchDevice: .trackpad)
        let mouse = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyW]),
            touchDevice: .magicMouse)
        let generic = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .twoFingerTap,
            action: .keyboardShortcut([.keyE]))
        let profile = GestureProfile(rules: [trackpad, mouse, generic])

        #expect(
            profile.matchingRule(
                for: .oneFingerTap, frontmostBundleID: nil,
                device: .trackpad)?.action == trackpad.action)
        #expect(
            profile.matchingRule(
                for: .oneFingerTap, frontmostBundleID: nil,
                device: .magicMouse)?.action == mouse.action)
        #expect(
            profile.matchingRule(
                for: .twoFingerTap, frontmostBundleID: nil,
                device: .magicMouse)?.action == generic.action)

        let encoded = try JSONEncoder().encode(GestureProfile(rules: [trackpad]))
        let decoded = try JSONDecoder().decode(GestureProfile.self, from: encoded)
        #expect(decoded.rules.first?.touchDevice == .trackpad)
    }

    @Test func prefersDeviceSpecificRuleOverGenericRule() {
        let generic = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyQ]))
        let mouse = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyW]),
            touchDevice: .magicMouse)

        #expect(
            GestureProfile(rules: [generic, mouse])
                .matchingRule(
                    for: .oneFingerTap, frontmostBundleID: nil,
                    device: .magicMouse)?.action == mouse.action)
    }

    @Test func prefersARegionRuleOverItsSideFallback() {
        let side = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTapLeftSide,
            action: .keyboardShortcut([.keyQ]))
        let corner = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTapUpperLeft,
            action: .keyboardShortcut([.keyW]))
        let profile = GestureProfile(rules: [side, corner])

        #expect(profile.matchingRule(for: .oneFingerTapUpperLeft, frontmostBundleID: nil)?.action == corner.action)
        #expect(profile.matchingRule(for: .oneFingerTapBottomLeft, frontmostBundleID: nil)?.action == side.action)
    }

    @Test func doesNotUseTrackpadSideRuleForMagicMouse() {
        let side = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTapLeftSide,
            action: .keyboardShortcut([.keyQ]),
            touchDevice: .trackpad)

        #expect(
            GestureProfile(rules: [side])
                .matchingRule(
                    for: .oneFingerTapLeftSideMiddle, frontmostBundleID: nil,
                    device: .magicMouse) == nil)
    }

    @Test func doesNotUseTrackpadFallbackForTouchBarGesture() {
        let trackpad = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerSwipeLeft,
            action: .keyboardShortcut([.keyQ]),
            touchDevice: .trackpad)

        #expect(
            GestureProfile(rules: [trackpad])
                .matchingRule(
                    for: .touchBarOneFingerSwipeLeft, frontmostBundleID: nil,
                    device: .touchBar) == nil)
    }

    @Test func modifierPriorityStillWinsOverDeviceSpecificity() {
        let modified = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyQ]),
            requiredModifiers: [.command])
        let mouse = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyW]),
            touchDevice: .magicMouse)

        #expect(
            GestureProfile(rules: [mouse, modified])
                .matchingRule(
                    for: .oneFingerTap, frontmostBundleID: nil,
                    activeModifiers: [.command], device: .magicMouse)?.action == modified.action)
    }

    @Test func modifierSpecificRuleWinsGenericRule() {
        let generic = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyQ]))
        let command = GestureRule(
            appName: "Global", appBundleID: "BT.G",
            gesture: .oneFingerTap,
            action: .keyboardShortcut([.keyW]),
            requiredModifiers: [.command])

        #expect(
            GestureProfile(rules: [generic, command])
                .matchingRule(
                    for: .oneFingerTap,
                    frontmostBundleID: "com.apple.Safari",
                    activeModifiers: [.command])?.action == .keyboardShortcut([.keyW]))
    }

    @Test func mergesImportedRulesWithoutOverwritingOrDuplicating() {
        let local = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.command, .keyT]))
        let importedConflict = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.control, .keyT]))
        let importedNew = GestureRule(
            appName: "Safari", appBundleID: "com.apple.Safari",
            gesture: .tipTapLeft,
            action: .keyboardShortcut([.command, .keyW]))
        let result = GestureProfile(rules: [local]).merging(
            GestureProfile(
                rules: [importedConflict, importedNew, importedNew],
                scrollModifiers: [
                    ScrollModifierRule(
                        appName: "Global", appBundleID: "BT.G",
                        modifier: .blockVertical)
                ]))

        #expect(result.rules.count == 2)
        #expect(result.rules.first?.action == local.action)
        #expect(result.scrollModifiers.count == 1)
    }

    @Test func fallsBackFromThreeFingerRegionToGenericTap() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .threeFingerTap,
                action: .keyboardShortcut([.keyQ]))
        ])

        #expect(
            profile.matchingRule(
                for: .threeFingerTapTop,
                frontmostBundleID: "com.apple.Safari")?.action == .keyboardShortcut([.keyQ]))
    }

    @Test func keepsSpecificThreeFingerRegionRuleBeforeGenericFallback() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .threeFingerTap,
                action: .keyboardShortcut([.keyQ])),
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .threeFingerTapTop,
                action: .keyboardShortcut([.keyW])),
        ])

        #expect(
            profile.matchingRule(
                for: .threeFingerTapTop,
                frontmostBundleID: "com.apple.Safari")?.action == .keyboardShortcut([.keyW]))
    }

    @Test func defaultProfileContainsCurrentBTTStyleRules() {
        let profile = GestureProfile.defaultBTTProfile
        let global = profile.rules.filter { $0.appBundleID == "BT.G" }
        #expect(global.allSatisfy { $0.touchDevice == .trackpad })
        #expect(Set(global.map(\.gesture)) == [
            .threeFingerSwipeLeft, .threeFingerSwipeRight, .threeFingerSwipeUp, .threeFingerSwipeDown, .threeFingerTap,
        ])

        #expect(profile.rules.contains {
            $0.appBundleID == "com.google.Chrome" &&
            $0.gesture == .tipTapRight &&
            $0.action == .keyboardShortcut([.control, .tab])
        })
        #expect(profile.rules.contains {
            $0.appBundleID == "com.google.Chrome" &&
            $0.gesture == .tipTapLeft &&
            $0.action == .keyboardShortcut([.control, .shift, .tab])
        })
        #expect(profile.rules.contains {
            $0.appBundleID == "BT.G" &&
            $0.gesture == .threeFingerSwipeLeft &&
            $0.action == .keyboardShortcut([.control, .shift, .leftArrow])
        })
    }

    @Test func doesNotUseGlobalFallbackForMetalBundles() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerTapTop,
                        action: .keyboardShortcut([.control, .shift, .downArrow])),
        ])

        #expect(profile.matchingRule(for: .oneFingerTapTop, frontmostBundleID: "com.ogura.metal") == nil)
        #expect(profile.matchingRule(for: .oneFingerTapTop, frontmostBundleID: "com.ogura.metal.dev") == nil)
        #expect(profile.matchingRule(for: .oneFingerTapTop, frontmostBundleID: "com.apple.Safari")?.appBundleID == "BT.G")
    }

    @Test func keepsSpecificMetalRulesEnabled() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerTapTop,
                        action: .keyboardShortcut([.control, .shift, .downArrow])),
            GestureRule(appName: "Metal Dev", appBundleID: "com.ogura.metal.dev",
                        gesture: .oneFingerTapTop,
                        action: .keyboardShortcut([.command, .keyT])),
        ])

        #expect(profile.matchingRule(for: .oneFingerTapTop, frontmostBundleID: "com.ogura.metal.dev")?.appBundleID == "com.ogura.metal.dev")
    }

    @Test func derivesRecognizerConfigurationFromEnabledRules() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerLongTouch,
                        action: .keyboardShortcut([.command, .keyT]),
                        configuration: .init(longTouchDuration: 0.8)),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerCircleClockwise,
                        action: .keyboardShortcut([.command, .keyR]),
                        configuration: .init(circleCompletion: 1.2)),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .twoFingerLongTouch,
                        action: .keyboardShortcut([.command, .keyW]),
                        configuration: .init(longTouchDuration: 0.2),
                        isEnabled: false),
        ])

        #expect(profile.recognitionConfiguration == .init(
                    longTouchDuration: 0.50,
                    longTouchDurations: [1: 0.8],
            circleCompletion: 1.2,
                    enabledTipTapGestures: [],
                    enabledGestures: [.oneFingerLongTouch, .oneFingerCircleClockwise]
        ))
    }

    @Test func displaysTargetedShortcutDestination() {
        let action = GestureAction.targetedShortcut([.command, .keyT], target: "/Applications/Editor.app", activate: false)
        #expect(action.displayName.contains("/Applications/Editor.app"))
    }

    @Test func exposesTrackpadScrollGestureNames() {
        #expect(GestureKind.trackpadScrollUp.displayName == "Trackpad Scroll Up")
        #expect(GestureKind.trackpadScrollDown.displayName == "Trackpad Scroll Down")
    }

    @Test func derivesLongTouchThresholdsPerFingerCount() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .oneFingerLongTouch,
                action: .keyboardShortcut([.command, .keyT]),
                configuration: .init(longTouchDuration: 0.8)),
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .twoFingerLongTouch,
                action: .keyboardShortcut([.command, .keyW]),
                configuration: .init(longTouchDuration: 0.2)),
        ])

        #expect(profile.recognitionConfiguration.longTouchDurations == [1: 0.8, 2: 0.2])
    }

    @Test func enablesImmediateTipTapRecognitionWhenTipSwipeIsUnused() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .tipTapRightTwoFinger,
                        action: .keyboardShortcut([.command, .keyT])),
        ])

        #expect(profile.recognitionConfiguration.immediateTipTapRecognition)
    }

    @Test func disablesImmediateTipTapRecognitionWhenTipSwipeIsConfigured() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .tipTapRightTwoFinger,
                        action: .keyboardShortcut([.command, .keyT])),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .tipSwipeLeftFingerRight,
                        action: .keyboardShortcut([.command, .rightArrow])),
        ])

        #expect(!profile.recognitionConfiguration.immediateTipTapRecognition)
    }

    @Test func enablesFourFingerTipTapRecognitionForFourFingerTipTapRule() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .tipTapRightFourFinger,
                        action: .keyboardShortcut([.command, .keyT])),
        ])

        #expect(profile.recognitionConfiguration.immediateTipTapRecognition)
        #expect(profile.recognitionConfiguration.fourFingerTipTapRecognition)
        #expect(profile.recognitionConfiguration.enabledTipTapGestures == [.tipTapRightFourFinger])
    }

    @Test func derivesDrawingTemplatesFromEnabledRules() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .customDrawing,
                        action: .keyboardShortcut([.keyQ]),
                        configuration: .init(drawingName: "right",
                                             drawingPoints: [.init(x: 0, y: 0), .init(x: 1, y: 0)],
                                             drawingMinimumScore: 0.82,
                                             drawingDirectionMatters: false)),
        ])

        #expect(profile.recognitionConfiguration.drawingTemplates == [
            .init(name: "right", points: [.init(x: 0, y: 0), .init(x: 1, y: 0)], directionMatters: false),
        ])
        #expect(profile.recognitionConfiguration.drawingMinimumScore == 0.82)
    }

    @Test func matchesSpecificAndGenericReleaseFallbacks() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .releaseLastFinger,
                        action: .keyboardShortcut([.keyQ])),
            GestureRule(appName: "Safari", appBundleID: "com.apple.Safari",
                        gesture: .releaseLastFingerAfterThreeFingers,
                        action: .keyboardShortcut([.keyW])),
        ])

        #expect(profile.matchingRule(for: .threeFingerTap, frontmostBundleID: "com.apple.Safari")?.gesture == .releaseLastFingerAfterThreeFingers)
        #expect(profile.matchingRule(for: .twoFingerTap, frontmostBundleID: "com.apple.Safari")?.gesture == .releaseLastFinger)
    }

    @Test func matchesGenericTwoFingerClickWhenBothSameRuleIsAbsent() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .twoFingerClick,
                        action: .keyboardShortcut([.keyQ])),
        ])

        #expect(profile.matchingRule(for: .twoFingerClickBothFingersSame, frontmostBundleID: nil)?.gesture == .twoFingerClick)
    }

    @Test func matchesGenericTapAndClickRulesFromSpecificRegions() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerTap,
                        action: .keyboardShortcut([.keyQ])),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .siriRemoteTouchpadClick,
                        action: .keyboardShortcut([.keyW])),
        ])

        #expect(profile.matchingRule(for: .oneFingerTapUpperRight, frontmostBundleID: nil)?.gesture == .oneFingerTap)
        #expect(profile.matchingRule(for: .magicMouseOneFingerTapLeft, frontmostBundleID: nil)?.gesture == .oneFingerTap)
        #expect(profile.matchingRule(for: .siriRemoteTouchpadClickLeft, frontmostBundleID: nil)?.gesture == .siriRemoteTouchpadClick)
    }

    @Test func matchesTouchBarSwipeTrackpadClassFallbacks() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .twoFingerSwipeLeft,
                        action: .keyboardShortcut([.keyQ])),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .fourFingerSwipeRight,
                        action: .keyboardShortcut([.keyW])),
        ])

        #expect(profile.matchingRule(for: .touchBarTwoFingerSwipeLeft, frontmostBundleID: nil)?.gesture == .twoFingerSwipeLeft)
        #expect(profile.matchingRule(for: .touchBarFourFingerSwipeRight, frontmostBundleID: nil)?.gesture == .fourFingerSwipeRight)
    }

    @Test func matchesMagicMouseTouchTopAsGenericTouchStartFallbacks() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .oneFingerTouchStart,
                        action: .keyboardShortcut([.keyQ])),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .twoFingerTouchStart,
                        action: .keyboardShortcut([.keyW])),
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .threeFingerTouchStart,
                        action: .keyboardShortcut([.keyE])),
        ])

        #expect(profile.matchingRule(for: .magicMouseOneFingerTouchTop, frontmostBundleID: nil)?.gesture == .oneFingerTouchStart)
        #expect(profile.matchingRule(for: .magicMouseTwoFingerTouchTop, frontmostBundleID: nil)?.gesture == .twoFingerTouchStart)
        #expect(profile.matchingRule(for: .magicMouseThreeFingerTouchTop, frontmostBundleID: nil)?.gesture == .threeFingerTouchStart)
    }

    @Test func requiresModifierKeysWhenMatchingRules() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .magicMouseScrollUp,
                        action: .keyboardShortcut([.keyQ]),
                        requiredModifiers: [.control]),
        ])

        #expect(profile.matchingRule(for: .magicMouseScrollUp, frontmostBundleID: nil) == nil)
        #expect(profile.matchingRule(for: .magicMouseScrollUp, frontmostBundleID: nil, activeModifiers: [.control])?.gesture == .magicMouseScrollUp)
    }

    @Test func matchesNormalMouseButtonNumber() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .normalMouseClick,
                        action: .keyboardShortcut([.keyQ]),
                        configuration: .init(mouseButtonNumber: 3)),
        ])

        #expect(profile.matchingRule(for: .normalMouseClick, frontmostBundleID: nil, mouseButtonNumber: 4) == nil)
        #expect(profile.matchingRule(for: .normalMouseClick, frontmostBundleID: nil, mouseButtonNumber: 3)?.action == .keyboardShortcut([.keyQ]))
    }

    @Test func matchesNormalMouseButtonComboNumbers() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .normalMouseButtonCombo,
                        action: .keyboardShortcut([.keyQ]),
                        configuration: .init(mouseButtonNumbers: [3, 4])),
        ])

        #expect(profile.matchingRule(for: .normalMouseButtonCombo, frontmostBundleID: nil,
                                     mouseButtonNumbers: [3]) == nil)
        #expect(profile.matchingRule(for: .normalMouseButtonCombo, frontmostBundleID: nil,
                                     mouseButtonNumbers: [4, 3])?.action == .keyboardShortcut([.keyQ]))
    }

    @Test func matchesFirstTouchThenReleaseCounts() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .firstTouchThenRelease,
                        action: .keyboardShortcut([.keyQ]),
                        configuration: .init(firstTouchFingerCount: 4, releasedFingerCount: 1)),
        ])

        #expect(profile.matchingRule(for: .firstTouchThenRelease, frontmostBundleID: nil,
                                     firstTouchFingerCount: 4, releasedFingerCount: 2) == nil)
        #expect(profile.matchingRule(for: .firstTouchThenRelease, frontmostBundleID: nil,
                                     firstTouchFingerCount: 4, releasedFingerCount: 1)?.action == .keyboardShortcut([.keyQ]))
    }

    @Test func matchesCustomTapSequenceOrder() {
        let profile = GestureProfile(rules: [
            GestureRule(appName: "Global", appBundleID: "BT.G",
                        gesture: .customTapSequence,
                        action: .keyboardShortcut([.keyQ]),
                        configuration: .init(customTapSequence: [2, 1, 4, 3])),
        ])

        #expect(profile.matchingRule(for: .customTapSequence, frontmostBundleID: nil,
                                     customTapSequence: [2, 1, 3, 4]) == nil)
        #expect(profile.matchingRule(for: .customTapSequence, frontmostBundleID: nil,
                                     customTapSequence: [2, 1, 4, 3])?.action == .keyboardShortcut([.keyQ]))
    }

    @Test func tracksInitialImportFlag() {
        let store = GestureProfileStore(profileKey: key, importedKey: importedKey, importerVersionKey: importerVersionKey)

        #expect(store.didImportBTT == false)
        #expect(store.bttImporterVersion == 0)
        store.markBTTImported()
        #expect(store.didImportBTT == true)
        #expect(store.bttImporterVersion == BTTGestureImporter.currentImporterVersion)
    }
}
