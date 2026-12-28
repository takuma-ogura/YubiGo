import Foundation
import Testing
import AppKit
import SQLite3
@testable import YubiGoCore

@Suite struct BTTGestureImportTests {
    @Test func mapsOneFingerFixedTipTapRightShortcutRow() {
        let row = BTTGestureRow(
            appName: "Google Chrome",
            appBundleID: "com.google.Chrome",
            gestureType: 114,
            isTrackpad: true,
            isEnabled: true,
            action: -1,
            shortcut: "59,48"
        )

        #expect(BTTGestureImporter.rule(from: row)?.gesture == .tipTapRight)
        #expect(BTTGestureImporter.rule(from: row)?.action == .keyboardShortcut([.control, .tab]))
    }

    @Test func mapsOneFingerFixedTipTapLeftShortcutRow() {
        let row = BTTGestureRow(
            appName: "Google Chrome",
            appBundleID: "com.google.Chrome",
            gestureType: 113,
            isTrackpad: true,
            isEnabled: true,
            action: -1,
            shortcut: "59,56,48"
        )

        #expect(BTTGestureImporter.rule(from: row)?.gesture == .tipTapLeft)
        #expect(BTTGestureImporter.rule(from: row)?.action == .keyboardShortcut([.control, .shift, .tab]))
    }

    @Test func mapsTwoFingerFixedTipTapRows() {
        #expect(BTTGestureImporter.rule(from: BTTGestureRow(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                                                           gestureType: 132, isTrackpad: true, isEnabled: true,
                                                           action: -1, shortcut: "55,13"))?.gesture == .tipTapLeftTwoFinger)
        #expect(BTTGestureImporter.rule(from: BTTGestureRow(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                                                           gestureType: 133, isTrackpad: true, isEnabled: true,
                                                           action: -1, shortcut: "55,17"))?.gesture == .tipTapRightTwoFinger)
        #expect(BTTGestureImporter.rule(from: BTTGestureRow(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                                                           gestureType: 138, isTrackpad: true, isEnabled: true,
                                                           action: -1, shortcut: "55,15"))?.gesture == .tipTapMiddle)
    }

    @Test func mapsThreeFingerFixedTipTapRows() {
        let row = BTTGestureRow(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                                gestureType: 137, isTrackpad: true, isEnabled: true,
                                action: -1, shortcut: "56,55,17")

        #expect(BTTGestureImporter.rule(from: row)?.gesture == .tipTapRightThreeFinger)
    }

    @Test func importsLegacySQLiteAmbiguousOfficialGestureIDs() {
        let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                gestureType: 181, isTrackpad: true, isEnabled: true,
                                action: -1, shortcut: "55,12")
        let corner = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                   gestureType: 182, isTrackpad: true, isEnabled: true,
                                   action: -1, shortcut: "55,13")

        #expect(BTTGestureImporter.rule(from: row)?.gesture == .twoFingerForceClickRightFingerHarder)
        #expect(BTTGestureImporter.rule(from: corner)?.gesture == .cornerClickTopLeft)
    }

    @Test func skipsMagicMouseAndDisabledRows() {
        let mouse = BTTGestureRow(appName: "Firefox", appBundleID: "org.mozilla.firefox",
                                  gestureType: 31, isTrackpad: false, isEnabled: true,
                                  action: -1, shortcut: "55,17")
        let disabled = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                     gestureType: 107, isTrackpad: true, isEnabled: false,
                                     action: -1, shortcut: "55,12")

        #expect(BTTGestureImporter.rule(from: mouse) == nil)
        #expect(BTTGestureImporter.rule(from: disabled) == nil)
    }

    @Test func mapsSupportedGestureCommandLeftClickAction() {
        let row = BTTGestureRow(appName: "Brave Browser", appBundleID: "com.brave.Browser",
                                gestureType: 138, isTrackpad: true, isEnabled: true,
                                action: 2, shortcut: "")

        #expect(BTTGestureImporter.rule(from: row)?.action == .commandLeftClick)
    }

    @Test func mapsOneFingerRegionTapRows() {
        let pairs: [(Int, GestureKind)] = [
            (100, .oneFingerTapLeftSide),
            (101, .oneFingerTapRightSide),
            (102, .oneFingerTapBottom),
            (103, .oneFingerTapTop),
            (104, .oneFingerTapLeftSideMiddle),
            (105, .oneFingerTapRightSideMiddle),
            (106, .oneFingerTapUpperLeft),
            (107, .oneFingerTapUpperRight),
            (108, .oneFingerTapBottomLeft),
            (109, .oneFingerTapBottomRight),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "59,56,123")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsTwoFingerMovementRows() {
        let pairs: [(Int, GestureKind)] = [
            (121, .twoFingerPinchIn),
            (122, .twoFingerPinchOut),
            (159, .twoFingerSwipeLeft),
            (160, .twoFingerSwipeRight),
            (161, .twoFingerSwipeUp),
            (162, .twoFingerSwipeDown),
            (165, .twoFingerSwipeFromLeftEdge),
            (166, .twoFingerSwipeFromRightEdge),
            (167, .twoFingerSwipeFromTopEdge),
            (168, .twoFingerSwipeFromBottomEdge),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsTwoAndThreeFingerTapRows() {
        let pairs: [(Int, GestureKind)] = [
            (110, .threeFingerTap),
            (163, .threeFingerDoubleTap),
            (173, .twoFingerTap),
            (179, .twoFingerDoubleTap),
            (216, .twoFingerTouchStart),
            (217, .threeFingerTouchStart),
            (222, .twoFingerLongTouch),
            (223, .threeFingerLongTouch),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsThreeFourAndFiveFingerMovementRows() {
        let pairs: [(Int, GestureKind)] = [
            (116, .fourFingerTap),
            (119, .fiveFingerTap),
            (123, .fourFingerSwipeUp),
            (124, .fourFingerSwipeDown),
            (125, .fourFingerSwipeLeft),
            (126, .fourFingerSwipeRight),
            (128, .fiveFingerSwipeLeft),
            (129, .fiveFingerSwipeRight),
            (130, .fiveFingerSwipeDown),
            (131, .fiveFingerSwipeUp),
            (169, .fourFingerDoubleTap),
            (194, .fourFingerPinchIn),
            (195, .fourFingerPinchOut),
            (197, .threeFingerPinchIn),
            (198, .threeFingerPinchOut),
            (200, .fiveFingerPinchIn),
            (201, .fiveFingerPinchOut),
            (218, .fourFingerTouchStart),
            (219, .fiveFingerTouchStart),
            (224, .fourFingerLongTouch),
            (225, .fiveFingerLongTouch),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsClickAndForceClickRows() {
        let pairs: [(Int, GestureKind)] = [
            (111, .threeFingerClick),
            (117, .fourFingerClick),
            (141, .fiveFingerClick),
            (153, .threeFingerClickSwipeLeft),
            (154, .threeFingerClickSwipeRight),
            (155, .threeFingerClickSwipeUp),
            (156, .threeFingerClickSwipeDown),
            (157, .cornerClickBottomLeft),
            (158, .cornerClickBottomRight),
            (170, .threeFingerForceClick),
            (171, .fourFingerForceClick),
            (172, .fiveFingerForceClick),
            (174, .twoFingerClick),
            (175, .twoFingerForceClick),
            (176, .twoFingerClickLeftFingerHarder),
            (177, .twoFingerClickRightFingerHarder),
            (178, .twoFingerClickBothFingersSame),
            (180, .twoFingerForceClickLeftFingerHarder),
            (183, .cornerClickTopRight),
            (184, .cornerForceClickTopLeft),
            (185, .cornerForceClickTopRight),
            (186, .cornerForceClickBottomLeft),
            (187, .cornerForceClickBottomRight),
            (188, .threeFingerClickLeftFingerHarder),
            (189, .threeFingerClickMiddleFingerHarder),
            (190, .threeFingerClickRightFingerHarder),
            (191, .threeFingerForceClickLeftFingerHarder),
            (192, .threeFingerForceClickMiddleFingerHarder),
            (193, .threeFingerForceClickRightFingerHarder),
            (203, .singleFingerForceClick),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsReleaseOneFingerAndTipSwipeRows() {
        let pairs: [(Int, GestureKind)] = [
            (142, .tipSwipeLeftFingerDown),
            (143, .tipSwipeLeftFingerUp),
            (145, .tipSwipeLeftFingerRight),
            (146, .tipSwipeLeftFingerLeft),
            (207, .oneFingerTap),
            (208, .oneFingerDoubleTap),
            (209, .releaseLastFingerAfterOneFinger),
            (210, .releaseLastFingerAfterTwoFingers),
            (211, .releaseLastFingerAfterThreeFingers),
            (212, .releaseLastFingerAfterFourFingers),
            (213, .releaseLastFingerAfterFiveFingers),
            (214, .releaseLastFinger),
            (215, .oneFingerTouchStart),
            (221, .oneFingerLongTouch),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsCircleEdgeTriangleMoveRows() {
        let pairs: [(Int, GestureKind)] = [
            (147, .triangleSwipeTopLeftCorner),
            (148, .triangleSwipeTopRightCorner),
            (149, .triangleSwipeBottomLeftCorner),
            (150, .triangleSwipeBottomRightCorner),
            (151, .fiveFingerTouchMove),
            (152, .threeFingerDragging),
            (199, .wholeHandTap),
            (226, .oneFingerCircleClockwise),
            (227, .oneFingerCircleCounterClockwise),
            (228, .oneFingerSwipeUpOnLeftEdge),
            (229, .oneFingerSwipeDownOnLeftEdge),
            (230, .oneFingerSwipeUpOnRightEdge),
            (231, .oneFingerSwipeDownOnRightEdge),
            (232, .oneFingerSwipeLeftOnTopEdge),
            (233, .oneFingerSwipeRightOnTopEdge),
            (234, .oneFingerSwipeLeftOnBottomEdge),
            (235, .oneFingerSwipeRightOnBottomEdge),
            (236, .twoFingerSwipeUpOnLeftEdge),
            (237, .twoFingerSwipeDownOnLeftEdge),
            (238, .twoFingerSwipeUpOnRightEdge),
            (239, .twoFingerSwipeDownOnRightEdge),
            (240, .twoFingerSwipeLeftOnTopEdge),
            (241, .twoFingerSwipeRightOnTopEdge),
            (242, .twoFingerSwipeLeftOnBottomEdge),
            (243, .twoFingerSwipeRightOnBottomEdge),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func mapsCustomSequenceAndDrawingRows() {
        let pairs: [(Int, GestureKind)] = [
            (164, .customTapSequence),
            (204, .threeFingerDrawing),
            (205, .fourFingerDrawing),
            (206, .fiveFingerDrawing),
            (220, .firstTouchThenRelease),
        ]

        for (type, kind) in pairs {
            let row = BTTGestureRow(appName: "Global", appBundleID: "BT.G",
                                    gestureType: type, isTrackpad: true, isEnabled: true,
                                    action: -1, shortcut: "55,17")

            #expect(BTTGestureImporter.rule(from: row)?.gesture == kind)
        }
    }

    @Test func importsFirstTouchThenReleaseConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 220, description: "First Touch With 4 Fingers Then Release 1")
        ).rules.first

        #expect(rule?.gesture == .firstTouchThenRelease)
        #expect(rule?.configuration?.firstTouchFingerCount == 4)
        #expect(rule?.configuration?.releasedFingerCount == 1)
    }

    @Test func importsCustomTapSequenceConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 164, description: "Custom Tap Sequence (4 Fingers): 2,1,4,3")
        ).rules.first

        #expect(rule?.gesture == .customTapSequence)
        #expect(rule?.configuration?.customTapSequence == [2, 1, 4, 3])
    }

    @Test func importsTrackpadJSONUsingTriggerClassSemantics() throws {
        let json = """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Google Chrome",
            "BTTAppBundleIdentifier": "com.google.Chrome",
            "BTTTriggers": [{
              "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
              "BTTTriggerType": 114,
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "59,48"
              }]
            }, {
              "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
              "BTTTriggerType": 164,
              "BTTEnabled": 1,
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            }]
          }]
        }
        """

        let profile = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8))

        #expect(
            profile.rules.contains {
                $0.appBundleID == "com.google.Chrome" && $0.gesture == .tipTapRight
                    && $0.action == .keyboardShortcut([.control, .tab])
            })
        #expect(profile.rules.contains {
            $0.gesture == .customTapSequence &&
            $0.action == .keyboardShortcut([.command, .keyT])
            })
        #expect(!profile.rules.contains { $0.gesture == .threeFingerSwipeLeft })
    }

    @Test func importsTopLevelTriggerArrayJSON() throws {
        let json = """
        [{
          "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
          "BTTTriggerType": 110,
          "BTTTriggerTypeDescriptionReadOnly": "3 Finger Tap",
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
        """

        let profile = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8))

        #expect(profile.rules.count == 1)
        #expect(profile.rules.first?.appName == "Global")
        #expect(profile.rules.first?.appBundleID == "BT.G")
        #expect(profile.rules.first?.gesture == .threeFingerTap)
        #expect(profile.rules.first?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsTopLevelAppArrayJSON() throws {
        let json = """
        [{
          "BTTAppName": "Google Chrome",
          "BTTAppBundleIdentifier": "com.google.Chrome",
          "BTTTriggers": [{
            "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
            "BTTTriggerType": 114,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "59,48"
            }]
          }]
        }]
        """

        let profile = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8))

        #expect(profile.rules.count == 1)
        #expect(profile.rules.first?.appName == "Google Chrome")
        #expect(profile.rules.first?.appBundleID == "com.google.Chrome")
        #expect(profile.rules.first?.gesture == .tipTapRight)
        #expect(profile.rules.first?.action == .keyboardShortcut([.control, .tab]))
    }

    @Test func importsCommonBTTShortcutKeyCodes() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
            type: 207,
            description: "1 Finger Tap",
            shortcut: "55,0,49,53,122"
            ))

        #expect(profile.rules.first?.action == .keyboardShortcut([.command, .keyA, .space, .escape, .f1]))
    }

    @Test func importsNavigationShortcutKeyCodes() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 207,
                description: "1 Finger Tap",
                shortcut: "55,115,116,117,119,121"
            ))

        #expect(
            profile.rules.first?.action
                == .keyboardShortcut([
                    .command, .home, .pageUp, .forwardDelete, .end, .pageDown,
                ]))
    }

    @Test func rejectsBundleIdentifierInShortcutApp() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 207,
                description: "1 Finger Tap",
                actionType: 128,
                actionExtra: "\"BTTShortcutApp\": \"com.apple.TextEdit\","
            ))

        #expect(profile.rules.isEmpty)
    }

    @Test func importsTargetedShortcutActionsInNestedActions() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "Global",
                  "BTTAppBundleIdentifier": "BT.G",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTEnabled": 1,
                    "BTTActionsToExecute": [{
                      "BTTPredefinedActionType": 128,
                      "BTTShortcutApp": "/Applications/TextEdit.app",
                      "BTTShortcutToSend": "55,17"
                    }]
                  }]
                }]
                """.utf8))

        #expect(profile.rules.count == 1)
        #expect(
            profile.rules.first?.action
                == .targetedShortcut(
                    [.command, .keyT],
                    target: "/Applications/TextEdit.app",
                    activate: false
                ))
    }

    @Test func rejectsUnsupportedMouseCursorTarget() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "Global",
                  "BTTAppBundleIdentifier": "BT.G",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTEnabled": 1,
                    "BTTPredefinedActionType": 128,
                    "BTTShortcutToSend": "55,17",
                    "BTTShortcutAppUnderCursor": "app under mouse cursor"
                  }]
                }]
                """.utf8))

        #expect(profile.rules.isEmpty)
    }

    @Test func rejectsUnknownBundleCursorTarget() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "Global",
                  "BTTAppBundleIdentifier": "BT.G",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTEnabled": 1,
                    "BTTPredefinedActionType": 128,
                    "BTTShortcutToSend": "55,17",
                    "BTTShortcutAppUnderCursor": "unknown target"
                  }]
                }]
                """.utf8))

        #expect(profile.rules.isEmpty)
    }

    @Test func rejectsInlineTargetedShortcutMetadataAndKeepsValidSibling() throws {
        let data = Data(
            """
            [{
              "BTTAppName": "Global",
              "BTTAppBundleIdentifier": "BT.G",
              "BTTTriggers": [
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17",
                  "BTTShortcutApp": "/Applications/TextEdit.app",
                  "BTTShortcutAppUnderCursor": "active app",
                  "BTTShortcutSwitchToAppFirst": 1
                },
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17"
                }
              ]
            }]
            """.utf8)

        let result = try BTTGestureImporter.touchShortcutImport(fromJSON: data)

        #expect(result.profile.rules.count == 1)
        #expect(result.skipped == 1)
        #expect(result.profile.rules.first?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsValidInlineTargetedShortcutAndKeepsTargetMetadata() throws {
        let profile = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "Global",
                  "BTTAppBundleIdentifier": "BT.G",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTEnabled": 1,
                    "BTTPredefinedActionType": 128,
                    "BTTShortcutToSend": "55,17",
                    "BTTShortcutApp": "/Applications/TextEdit.app",
                    "BTTShortcutAppUnderCursor": "com.apple.TextEdit",
                    "BTTShortcutSwitchToAppFirst": 1
                  }]
                }]
                """.utf8))

        #expect(profile.rules.count == 1)
        #expect(
            profile.rules.first?.action
                == .targetedShortcut(
                    [.command, .keyT],
                    target: "com.apple.TextEdit",
                    activate: true
                ))
    }

    @Test func countsDisabledAndUnsupportedTouchTriggersInImportSummary() throws {
        let data = Data(
            """
            [{
              "BTTAppName": "Global",
              "BTTAppBundleIdentifier": "BT.G",
              "BTTTriggers": [
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17"
                },
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                  "BTTEnabled": 0,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17"
                },
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 999,
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17"
                },
                {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 128,
                  "BTTShortcutToSend": "55,17",
                  "BTTShortcutApp": "com.apple.TextEdit"
                }
              ]
            }]
            """.utf8)

        let result = try BTTGestureImporter.touchShortcutImport(fromJSON: data)

        #expect(result.profile.rules.count == 1)
        #expect(result.skipped == 3)
    }

    @Test func prefersNumericTrackpadIDOverEditableDescription() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 114,
                description: "TipTap Left"
            )
        ).rules.first

        #expect(rule?.gesture == .tipTapRight)
    }

    @Test func settingsImportPrefersNumericIDForLegacyDescriptionAlias() throws {
        let profile = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: trackpadJSON(type: 110, description: "3 Finger Tap")
        )

        #expect(profile.rules.first?.gesture == .fourFingerTap)
    }

    @Test func rejectsShortcutPhasesInTheBroadJSONImporter() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 207,
                description: "1 Finger Tap",
                actionExtra: "\"BTTShortcutUpDown\": \"onlyUp\","
            ))

        #expect(profile.rules.isEmpty)
    }

    @Test func rejectsTouchTriggersWithAdvancedConditions() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "Global",
                  "BTTAppBundleIdentifier": "BT.G",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTTriggerConditionsData": "{\\"BTTActiveAppBundleIdentifier\\":\\"com.apple.TextEdit\\"}",
                    "BTTEnabled": 1,
                    "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                  }]
                }]
                """.utf8))

        #expect(profile.rules.isEmpty)
    }

    @Test func rejectsNamedAppWithoutBundleIdentifier() throws {
        let profile = try BTTGestureImporter.importProfile(
            fromJSON: Data(
                """
                [{
                  "BTTAppName": "TextEdit",
                  "BTTTriggers": [{
                    "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                    "BTTTriggerType": 114,
                    "BTTTriggerTypeDescriptionReadOnly": "TipTap Right",
                    "BTTEnabled": 1,
                    "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                  }]
                }]
                """.utf8))

        #expect(profile.rules.isEmpty)
    }

    @Test func importsBTTShortcutDigitsPunctuationNumpadAndRightModifiers() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
            type: 207,
            description: "1 Finger Tap",
            shortcut: "63,62,61,60,54,18,29,41,43,67,82"
        ))

        #expect(profile.rules.first?.action == .keyboardShortcut([
            .function, .rightControl, .rightOption, .rightShift, .rightCommand,
            .digit1, .digit0, .semicolon, .comma, .numpadMultiply, .numpad0,
        ]))
    }

    @Test func importsShortcutModifierKeysAlternative() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
            type: 207,
            description: "1 Finger Tap",
            shortcut: nil,
            actionExtra: """
            "BTTShortcutModifierKeys": 1179648,
            "BTTShortcutKeyCode": 17
            """
        ))

        #expect(profile.rules.first?.action == .keyboardShortcut([.command, .shift, .keyT]))
    }

    @Test func importsKeyboardLikePredefinedActions() throws {
        let pairs: [(Int, GestureAction)] = [
            (33, .keyboardShortcut([.f1])),
            (44, .keyboardShortcut([.f12])),
            (189, .keyboardShortcut([.escape])),
            (60, .keyboardShortcut([.pageUp])),
            (61, .keyboardShortcut([.pageDown])),
            (62, .keyboardShortcut([.home])),
            (63, .keyboardShortcut([.end])),
            (64, .keyboardShortcut([.forwardDelete])),
        ]

        for (actionType, expected) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
                type: 207,
                description: "1 Finger Tap",
                actionType: actionType
            ))

            #expect(profile.rules.first?.action == expected)
        }
    }

    @Test func importsMouseClickPredefinedActions() throws {
        let pairs: [(Int, GestureAction)] = [
            (1, .mouseClick(.middle)),
            (3, .mouseClick(.left)),
            (4, .mouseClick(.right)),
            (54, .mouseClick(.left, clickCount: 2)),
            (87, .mouseClick(.left, modifiers: [.control])),
            (88, .mouseClick(.left, modifiers: [.option])),
            (149, .mouseClick(.left, clickCount: 2, modifiers: [.command])),
            (111, .mouseClick(.left, modifiers: [.command, .shift])),
        ]

        for (actionType, expected) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
                type: 207,
                description: "1 Finger Tap",
                shortcut: nil,
                actionType: actionType
            ))

            #expect(profile.rules.first?.action == expected)
        }
    }

    @Test func importsCustomMouseClickAction() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
            type: 207,
            description: "1 Finger Tap",
            shortcut: nil,
            actionType: 119,
            actionExtra: """
            "BTTClickType": "double_left",
            "BTTModifiers": ["shift", "command"],
            "BTTClickDownUpConfig": "downAndUp",
            """
        ))

        #expect(profile.rules.first?.action == .mouseClick(.left, clickCount: 2, modifiers: [.shift, .command]))
    }

    @Test func importsCustomMouseClickObjectConfig() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
            type: 207,
            description: "1 Finger Tap",
            shortcut: nil,
            actionType: 119,
            actionExtra: """
            "BTTCustomClickConfig": {
              "BTTClickCount": 2,
              "BTTClickButton": 2
            },
            "BTTCustomClickUpDownConfig": "0",
            """
        ))

        #expect(profile.rules.first?.action == .mouseClick(.middle, clickCount: 2))
    }

    @Test func rejectsOutOfRangeCustomClickCounts() throws {
        for count in [0, 100, 101] {
            let data = trackpadJSON(type: 207, description: "1 Finger Tap", shortcut: nil,
                                    actionType: 119, actionExtra: """
                                    "BTTCustomClickConfig": {"BTTClickCount": \(count), "BTTClickButton": 2},
                                    "BTTCustomClickUpDownConfig": "0",
                                    """)
            let source = try BTTGestureImporter.presetImport(fromJSON: data)
            let expected: [GestureAction] = count == 100 ? [.mouseClick(.middle, clickCount: 100)] : []
            #expect(source.profile.rules.map(\.action) == expected)
            #expect(source.skipped == (expected.isEmpty ? 1 : 0))
            #expect(try BTTGestureImporter.importProfile(fromJSON: data).rules.map(\.action) == expected)
        }
    }

    @Test func importsLegacyCustomMouseDownAndUpActions() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: Data("""
        [{
          "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
          "BTTTriggerType": 112,
          "BTTTriggerTypeDescriptionReadOnly": "3 Finger Click",
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTActionCategory": 3,
            "BTTPredefinedActionType": 119,
            "BTTCustomClickConfig": "0100",
            "BTTCustomClickUpDownConfig": "2"
          }, {
            "BTTPredefinedActionType": 119,
            "BTTCustomClickConfig": "0100",
            "BTTCustomClickUpDownConfig": "1"
          }]
        }]
        """.utf8))

        #expect(profile.rules.map(\.gesture) == [.releaseLastFingerAfterThreeFingers, .threeFingerClick])
        #expect(profile.rules.map(\.action) == [
            .mouseClick(.middle, phase: .up),
            .mouseClick(.middle, phase: .down),
        ])
    }

    @Test func importsTrackpadJSONPositionTapAndClickHoldGestures() throws {
        let pairs: [(Int, String, GestureKind)] = [
            (139, "3 Finger Tap Bottom", .threeFingerTapBottom),
            (140, "3 Finger Tap Top", .threeFingerTapTop),
            (181, "3 Finger Click & Hold", .threeFingerClickHold),
            (182, "4 Finger Click & Hold", .fourFingerClickHold),
            (181, "2 Finger Force Click (Right Finger Harder)", .twoFingerForceClickRightFingerHarder),
            (182, "Corner Click Top Left", .cornerClickTopLeft),
        ]

        for (type, description, kind) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: type, description: description))

            #expect(profile.rules.first?.gesture == kind)
        }
    }

    @Test func importsTrackpadJSONRotateGesturesUsingDescriptions() throws {
        let left = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 117, description: "Rotate Left")
        ).rules.first
        let right = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 118, description: "Rotate Right")
        ).rules.first

        #expect(left?.gesture == .rotateLeft)
        #expect(right?.gesture == .rotateRight)
    }

    @Test func importsTrackpadTouchReleaseActionCategoryAsReleaseGesture() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 111, description: "3 Finger Click", actionCategory: 3)
        ).rules.first

        #expect(rule?.gesture == .releaseLastFingerAfterThreeFingers)
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsTrackpadDedicatedTouchReleaseActionCategory() throws {
        let json = dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeTouchpadAll",
                                         triggerType: 111,
                                         description: "3 Finger Click",
                                         categoryKey: "BTTActionCategoryTouchRelease")
        let rule = try BTTGestureImporter.importProfile(fromJSON: json).rules.first

        #expect(rule?.gesture == .releaseLastFingerAfterThreeFingers)
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsTrackpadLongPressActionCategoryAsLongTouchGesture() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 110, description: "3 Finger Tap", actionCategory: 2)
        ).rules.first

        #expect(rule?.gesture == .threeFingerLongTouch)
    }

    @Test func importsTrackpadJSONAdditionalConfiguration() throws {
        let longTouch = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 221, description: "1 Finger Long Touch", additionalConfiguration: "0.8")
        ).rules.first
        let circle = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 226, description: "1 Finger Circle Clockwise", additionalConfiguration: "1.2")
        ).rules.first

        #expect(longTouch?.gesture == .oneFingerLongTouch)
        #expect(longTouch?.configuration?.longTouchDuration == 0.8)
        #expect(circle?.gesture == .oneFingerCircleClockwise)
        #expect(circle?.configuration?.circleCompletion == 1.2)
    }

    @Test func importsDrawingJSONTriggerName() throws {
        let path = NSBezierPath()
        path.move(to: .init(x: 0, y: 0))
        path.line(to: .init(x: 100, y: 0))
        let encodedPath = try NSKeyedArchiver.archivedData(withRootObject: path, requiringSecureCoding: false)
            .base64EncodedString()
        let json = """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Global",
            "BTTAppBundleIdentifier": "BT.G",
            "BTTTriggers": [{
              "BTTTriggerClass": "BTTTriggerTypeDrawings",
              "BTTTriggerType": 620,
              "BTTTriggerConfig": {
                "BTTDrawingName": "tab-right",
                "BTTRequiredDrawingCertainty": "0.82",
                "BTTDrawingDirectionShouldMatter": "1",
                "BTTDrawingBezierPath": "\(encodedPath)"
              },
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "59,48"
              }]
            }]
          }]
        }
        """

        let rule = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8)).rules.first

        #expect(rule?.gesture == .customDrawing)
        #expect(rule?.configuration?.drawingName == "tab-right")
        #expect(rule?.configuration?.drawingMinimumScore == 0.82)
        #expect(rule?.configuration?.drawingDirectionMatters == true)
        #expect((rule?.configuration?.drawingPoints?.count ?? 0) >= 2)
        #expect(rule?.action == .keyboardShortcut([.control, .tab]))
    }

    @Test func importsDrawingJSONNumericAndBooleanConfig() throws {
        let json = """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Global",
            "BTTAppBundleIdentifier": "BT.G",
            "BTTTriggers": [{
              "BTTTriggerClass": "BTTTriggerTypeDrawings",
              "BTTTriggerType": 620,
              "BTTTriggerConfig": {
                "BTTDrawingName": "tab-left",
                "BTTRequiredDrawingCertainty": 0.82,
                "BTTDrawingDirectionShouldMatter": false
              },
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "59,56,48"
              }]
            }]
          }]
        }
        """

        let rule = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8)).rules.first

        #expect(rule?.gesture == .customDrawing)
        #expect(rule?.configuration?.drawingName == "tab-left")
        #expect(rule?.configuration?.drawingMinimumScore == 0.82)
        #expect(rule?.configuration?.drawingDirectionMatters == false)
        #expect(rule?.action == .keyboardShortcut([.control, .shift, .tab]))
    }


    @Test func importsMagicMouseJSONGesture() throws {
        let json = """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Global",
            "BTTAppBundleIdentifier": "BT.G",
            "BTTTriggers": [{
              "BTTTriggerClass": "BTTTriggerTypeMagicMouse",
              "BTTTriggerType": 16,
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "55,123"
              }]
            }]
          }]
        }
        """

        let profile = try BTTGestureImporter.importProfile(fromJSON: Data(json.utf8))

        #expect(profile.rules.count == 1)
        #expect(profile.rules.first?.appBundleID == "BT.G")
        #expect(profile.rules.first?.gesture == .tipTapLeft)
        #expect(profile.rules.first?.action == .keyboardShortcut([.command, .leftArrow]))
    }

    @Test func importsOnlySingleTouchShortcutActions() throws {
        let profile = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: Data(
                """
                {
                  "BTTPresetContent": [{
                    "BTTAppName": "Global",
                    "BTTAppBundleIdentifier": "BT.G",
                    "BTTTriggers": [
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 0,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 3, "BTTShortcutToSend": "55,17"}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17", "BTTEnabled": 0}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [
                          {"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"},
                          {"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,18"}
                        ]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchBarTrackpad",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeMagicMouse",
                        "BTTTriggerType": 16,
                        "BTTTriggerTypeDescription": "",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,17"}]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTEnabled": 1,
                        "BTTActionsToExecute": [{
                          "BTTPredefinedActionType": 264,
                          "BTTShortcutToSend": "55,17",
                          "BTTShortcutUpDown": "onlyUp"
                        }]
                      },
                      {
                        "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                        "BTTTriggerType": 114,
                        "BTTTriggerTypeDescription": "TipTap Right",
                        "BTTPredefinedActionType": 264,
                        "BTTShortcutToSend": "55,17",
                        "BTTAdditionalActions": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,18"}],
                        "BTTEnabled": 1
                      }
                    ]
                  }]
                }
                """.utf8))

        #expect(profile.rules.count == 2)
        #expect(profile.rules.map(\.touchDevice) == [.trackpad, .magicMouse])
        #expect(
            profile.rules.map(\.action) == [
                .keyboardShortcut([.command, .keyT]),
                .keyboardShortcut([.command, .keyT]),
            ])
    }

    @Test func importsTopLevelShortcutButRejectsUnsupportedVariants() throws {
        let profile = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: Data(
                """
                [{
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescription": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17"
                }, {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescription": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17",
                  "BTTAdditionalActions": []
                }, {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescription": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17",
                  "BTTAdditionalActions": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,18"}]
                }, {
                  "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                  "BTTTriggerType": 114,
                  "BTTTriggerTypeDescription": "TipTap Right",
                  "BTTEnabled": 1,
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "55,17",
                  "BTTShortcutUpDown": "onlyDown"
                }]
                """.utf8))

        #expect(profile.rules.count == 2)
        #expect(profile.rules.allSatisfy { $0.touchDevice == .trackpad })
    }

    @Test func importsMagicMouseSpecificJSONGestures() throws {
        let pairs: [(Int, String, GestureKind)] = [
            (2, "1 Finger Tap Left", .magicMouseOneFingerTapLeft),
            (3, "1 Finger Tap Right", .magicMouseOneFingerTapRight),
            (18, "Scroll Up", .magicMouseScrollUp),
            (19, "Scroll Down", .magicMouseScrollDown),
            (23, "1 Finger Middle Click", .magicMouseOneFingerMiddleClick),
            (24, "1 Finger Tap Middle", .magicMouseOneFingerTapMiddle),
            (32, "1 Finger Tap Above Apple", .magicMouseOneFingerTapAboveApple),
            (33, "1 Finger Swipe Down", .oneFingerSwipeDown),
            (34, "1 Finger Swipe Up", .oneFingerSwipeUp),
            (35, "1 Finger Swipe Left", .oneFingerSwipeLeft),
            (36, "1 Finger Swipe Right", .oneFingerSwipeRight),
            (38, "2 Finger Touch Top", .magicMouseTwoFingerTouchTop),
            (39, "3 Finger Touch Top", .magicMouseThreeFingerTouchTop),
            (40, "1 Finger Touch Top", .magicMouseOneFingerTouchTop),
        ]

        for (type, description, kind) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: magicMouseJSON(type: type, description: description))

            #expect(profile.rules.first?.gesture == kind)
        }
    }

    @Test func importsMagicMouseTouchReleaseActionCategoryAsReleaseGesture() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: magicMouseJSON(type: 5, description: "2 Finger Swipe Left", actionCategory: 3)
        ).rules.first

        #expect(rule?.gesture == .releaseLastFingerAfterTwoFingers)
    }

    @Test func importsMagicMouseDedicatedTouchReleaseActionCategory() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMagicMouse",
                                            triggerType: 5,
                                            description: "2 Finger Swipe Left",
                                            categoryKey: "BTTActionCategoryTouchRelease")
        ).rules.first

        #expect(rule?.gesture == .releaseLastFingerAfterTwoFingers)
    }

    @Test func importsMagicMouseLongPressActionCategoryAsLongTouchGesture() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: magicMouseJSON(type: 4, description: "2 Finger Tap", actionCategory: 2)
        ).rules.first

        #expect(rule?.gesture == .twoFingerLongTouch)
    }

    @Test func importsRequiredModifierKeys() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: magicMouseJSON(
            type: 18,
            description: "Scroll Up",
            extra: "\"BTTRequiredModifierKeys\": 393216,"
        ))

        #expect(profile.rules.first?.gesture == .magicMouseScrollUp)
        #expect(profile.rules.first?.requiredModifiers == [.control, .shift])
    }

    @Test func importsMagicMouseCollidingIDsUsingDescriptions() throws {
        let pairs: [(Int, String, GestureKind)] = [
            (52, "Release Last Finger After Previous Touch With 1 Finger", .releaseLastFingerAfterOneFinger),
            (52, "1 Finger Touch Start", .oneFingerTouchStart),
            (53, "Release Last Finger After Previous Touch With 2 Fingers", .releaseLastFingerAfterTwoFingers),
            (53, "2 Finger Touch Start", .twoFingerTouchStart),
            (54, "Release Last Finger After Previous Touch With 3 Fingers", .releaseLastFingerAfterThreeFingers),
            (54, "3 Finger Touch Start", .threeFingerTouchStart),
            (55, "Release Last Finger After Previous Touch With 4 Fingers", .releaseLastFingerAfterFourFingers),
            (55, "4 Finger Touch Start", .fourFingerTouchStart),
            (56, "Release Last Finger After Previous Touch With 5 Fingers", .releaseLastFingerAfterFiveFingers),
            (56, "5 Finger Touch Start", .fiveFingerTouchStart),
            (60, "TipSwipe Left Finger Up", .tipSwipeLeftFingerUp),
            (60, "4 Finger Long Touch", .fourFingerLongTouch),
            (61, "TipSwipe Left Finger Down", .tipSwipeLeftFingerDown),
            (61, "5 Finger Long Touch", .fiveFingerLongTouch),
            (62, "1 Finger Circle Clockwise", .oneFingerCircleClockwise),
            (62, "2 Finger Double-Tap", .twoFingerDoubleTap),
            (63, "1 Finger Circle Counter-Clockwise", .oneFingerCircleCounterClockwise),
            (63, "3 Finger Double-Tap", .threeFingerDoubleTap),
        ]

        for (type, description, kind) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: magicMouseJSON(type: type, description: description))

            #expect(profile.rules.first?.gesture == kind)
        }
    }

    @Test func importsReadOnlyGestureDescriptionBeforeCustomDescription() throws {
        let trackpad = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeTouchpadAll",
            type: 181,
            description: "CAD pan",
            descriptionReadOnly: "3 Finger Click & Hold"
        )).rules.first
        let magicMouse = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeMagicMouse",
            type: 62,
            description: "Window switcher",
            descriptionReadOnly: "2 Finger Double-Tap"
        )).rules.first

        #expect(trackpad?.gesture == .threeFingerClickHold)
        #expect(magicMouse?.gesture == .twoFingerDoubleTap)
    }

    @Test func importsOfficialDescriptionAliasesBeforeMismatchedIDs() throws {
        let release = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeTouchpadAll",
            type: 110,
            description: "custom",
            descriptionReadOnly: "Release Last Finger Regardless of How Many Were Touching Before"
        )).rules.first
        let continuous = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeTouchpadAll",
            type: 110,
            description: "custom",
            descriptionReadOnly: "1 Finger Swipe Up on Left Edge (Continuous)"
        )).rules.first
        let magicSwipe = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeMagicMouse",
            type: 1,
            description: "custom",
            descriptionReadOnly: "2 Finger Swipe Left"
        )).rules.first
        let magicRegion = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
            triggerClass: "BTTTriggerTypeMagicMouse",
            type: 1,
            description: "custom",
            descriptionReadOnly: "1 Finger Tap Left"
        )).rules.first

        #expect(release?.gesture == .releaseLastFinger)
        #expect(continuous?.gesture == .oneFingerSwipeUpOnLeftEdge)
        #expect(magicSwipe?.gesture == .twoFingerSwipeLeft)
        #expect(magicRegion?.gesture == .magicMouseOneFingerTapLeft)
    }

    @Test func importsOfficialTrackpadDescriptions() throws {
        let pairs: [(String, GestureKind)] = [
            ("Release Last Finger Regardless of How Many Were Touching Before", .releaseLastFinger),
            ("Release Last Finger After Previous Touch With 1 Finger", .releaseLastFingerAfterOneFinger),
            ("Release Last Finger After Previous Touch With 2 Fingers", .releaseLastFingerAfterTwoFingers),
            ("Release Last Finger After Previous Touch With 3 Fingers", .releaseLastFingerAfterThreeFingers),
            ("Release Last Finger After Previous Touch With 4 Fingers", .releaseLastFingerAfterFourFingers),
            ("Release Last Finger After Previous Touch With 5 Fingers", .releaseLastFingerAfterFiveFingers),
            ("1 Finger Touch Start", .oneFingerTouchStart),
            ("1 Finger Long Touch", .oneFingerLongTouch),
            ("1 Finger Circle Clockwise", .oneFingerCircleClockwise),
            ("1 Finger Circle Counter-Clockwise", .oneFingerCircleCounterClockwise),
            ("Corner Click Bottom Left", .cornerClickBottomLeft),
            ("Corner Click Bottom Right", .cornerClickBottomRight),
            ("Corner Click Top Left", .cornerClickTopLeft),
            ("Corner Click Top Right", .cornerClickTopRight),
            ("Corner Force Click Top Left", .cornerForceClickTopLeft),
            ("Corner Force Click Top Right", .cornerForceClickTopRight),
            ("Corner Force Click Bottom Left", .cornerForceClickBottomLeft),
            ("Corner Force Click Bottom Right", .cornerForceClickBottomRight),
            ("1 Finger Tap", .oneFingerTap),
            ("1 Finger Double Tap", .oneFingerDoubleTap),
            ("Single Finger Force Click", .singleFingerForceClick),
            ("1 Finger Tap Left Side", .oneFingerTapLeftSide),
            ("1 Finger Tap Right Side", .oneFingerTapRightSide),
            ("1 Finger Tap Bottom", .oneFingerTapBottom),
            ("1 Finger Tap Top", .oneFingerTapTop),
            ("1 Finger Tap Left Side Middle", .oneFingerTapLeftSideMiddle),
            ("1 Finger Tap Right Side Middle", .oneFingerTapRightSideMiddle),
            ("1 Finger Tap Upper Left", .oneFingerTapUpperLeft),
            ("1 Finger Tap Upper Right", .oneFingerTapUpperRight),
            ("1 Finger Tap Bottom Left", .oneFingerTapBottomLeft),
            ("1 Finger Tap Bottom Right", .oneFingerTapBottomRight),
            ("1 Finger Swipe Up on Left Edge (Continuous)", .oneFingerSwipeUpOnLeftEdge),
            ("1 Finger Swipe Down on Left Edge (Continuous)", .oneFingerSwipeDownOnLeftEdge),
            ("1 Finger Swipe Up on Right Edge (Continuous)", .oneFingerSwipeUpOnRightEdge),
            ("1 Finger Swipe Down on Right Edge (Continuous)", .oneFingerSwipeDownOnRightEdge),
            ("1 Finger Swipe Left on Top Edge (Continuous)", .oneFingerSwipeLeftOnTopEdge),
            ("1 Finger Swipe Right on Top Edge (Continuous)", .oneFingerSwipeRightOnTopEdge),
            ("1 Finger Swipe Left on Bottom Edge (Continuous)", .oneFingerSwipeLeftOnBottomEdge),
            ("1 Finger Swipe Right on Bottom Edge (Continuous)", .oneFingerSwipeRightOnBottomEdge),
            ("2 Finger Swipe Up on Left Edge (Continuous)", .twoFingerSwipeUpOnLeftEdge),
            ("2 Finger Swipe Down on Left Edge (Continuous)", .twoFingerSwipeDownOnLeftEdge),
            ("2 Finger Swipe Up on Right Edge (Continuous)", .twoFingerSwipeUpOnRightEdge),
            ("2 Finger Swipe Down on Right Edge (Continuous)", .twoFingerSwipeDownOnRightEdge),
            ("2 Finger Swipe Left on Top Edge (Continuous)", .twoFingerSwipeLeftOnTopEdge),
            ("2 Finger Swipe Right on Top Edge (Continuous)", .twoFingerSwipeRightOnTopEdge),
            ("2 Finger Swipe Left on Bottom Edge (Continuous)", .twoFingerSwipeLeftOnBottomEdge),
            ("2 Finger Swipe Right on Bottom Edge (Continuous)", .twoFingerSwipeRightOnBottomEdge),
            ("2 Finger Touch Start", .twoFingerTouchStart),
            ("2 Finger Long Touch", .twoFingerLongTouch),
            ("2 Finger Tap", .twoFingerTap),
            ("2 Finger Double-Tap", .twoFingerDoubleTap),
            ("2 Finger Click", .twoFingerClick),
            ("2 Finger Force Click", .twoFingerForceClick),
            ("2 Finger Click (Left Finger Harder)", .twoFingerClickLeftFingerHarder),
            ("2 Finger Click (Right Finger Harder)", .twoFingerClickRightFingerHarder),
            ("2 Finger Click (Both Fingers Same)", .twoFingerClickBothFingersSame),
            ("2 Finger Force Click (Left Finger Harder)", .twoFingerForceClickLeftFingerHarder),
            ("2 Finger Force Click (Right Finger Harder)", .twoFingerForceClickRightFingerHarder),
            ("2 Finger Swipe Left", .twoFingerSwipeLeft),
            ("2 Finger Swipe Right", .twoFingerSwipeRight),
            ("2 Finger Swipe Up", .twoFingerSwipeUp),
            ("2 Finger Swipe Down", .twoFingerSwipeDown),
            ("2 Finger Swipe From Left Edge", .twoFingerSwipeFromLeftEdge),
            ("2 Finger Swipe From Right Edge", .twoFingerSwipeFromRightEdge),
            ("2 Finger Swipe From Top Edge", .twoFingerSwipeFromTopEdge),
            ("2 Finger Swipe From Bottom Edge", .twoFingerSwipeFromBottomEdge),
            ("2 Finger Pinch In", .twoFingerPinchIn),
            ("2 Finger Pinch Out", .twoFingerPinchOut),
            ("TipTap Left (2 Fingers Fix)", .tipTapLeftTwoFinger),
            ("TipTap Right (2 Fingers Fix)", .tipTapRightTwoFinger),
            ("TipTap Middle (2 Fingers Fix)", .tipTapMiddle),
            ("TipSwipe Left Finger Down (2 Fingers Fix)", .tipSwipeLeftFingerDown),
            ("TipSwipe Left Finger Up (2 Fingers Fix)", .tipSwipeLeftFingerUp),
            ("TipSwipe Left Finger Right (2 Fingers Fix)", .tipSwipeLeftFingerRight),
            ("TipSwipe Left Finger Left (2 Fingers Fix)", .tipSwipeLeftFingerLeft),
            ("3 Finger Touch Start", .threeFingerTouchStart),
            ("3 Finger Long Touch", .threeFingerLongTouch),
            ("3 Finger Tap", .threeFingerTap),
            ("3 Finger Double-Tap", .threeFingerDoubleTap),
            ("3 Finger Click", .threeFingerClick),
            ("3 Finger Force Click", .threeFingerForceClick),
            ("3 Finger Click & Hold", .threeFingerClickHold),
            ("3 Finger Click (Left Finger Harder)", .threeFingerClickLeftFingerHarder),
            ("3 Finger Click (Middle Finger Harder)", .threeFingerClickMiddleFingerHarder),
            ("3 Finger Click (Right Finger Harder)", .threeFingerClickRightFingerHarder),
            ("3 Finger Force Click (Left Finger Harder)", .threeFingerForceClickLeftFingerHarder),
            ("3 Finger Force Click (Middle Finger Harder)", .threeFingerForceClickMiddleFingerHarder),
            ("3 Finger Force Click (Right Finger Harder)", .threeFingerForceClickRightFingerHarder),
            ("3 Finger Swipe Up", .threeFingerSwipeUp),
            ("3 Finger Swipe Down", .threeFingerSwipeDown),
            ("3 Finger Swipe Left", .threeFingerSwipeLeft),
            ("3 Finger Swipe Right", .threeFingerSwipeRight),
            ("3 Finger Pinch In", .threeFingerPinchIn),
            ("3 Finger Pinch Out", .threeFingerPinchOut),
            ("3 Finger Tap Bottom", .threeFingerTapBottom),
            ("3 Finger Tap Top", .threeFingerTapTop),
            ("3 Finger Dragging", .threeFingerDragging),
            ("3 Finger Clickswipe Left", .threeFingerClickSwipeLeft),
            ("3 Finger Clickswipe Right", .threeFingerClickSwipeRight),
            ("3 Finger Clickswipe Up", .threeFingerClickSwipeUp),
            ("3 Finger Clickswipe Down", .threeFingerClickSwipeDown),
            ("TipTap Left (3 Fingers Fix)", .tipTapLeftThreeFinger),
            ("TipTap Right (3 Fingers Fix)", .tipTapRightThreeFinger),
            ("TipTap Left (4 Fingers Fix)", .tipTapLeftFourFinger),
            ("TipTap Right (4 Fingers Fix)", .tipTapRightFourFinger),
            ("Triangle Swipe Top Left Corner", .triangleSwipeTopLeftCorner),
            ("Triangle Swipe Top Right Corner", .triangleSwipeTopRightCorner),
            ("Triangle Swipe Bottom Left Corner", .triangleSwipeBottomLeftCorner),
            ("Triangle Swipe Bottom Right Corner", .triangleSwipeBottomRightCorner),
            ("3 Finger Drawing", .threeFingerDrawing),
            ("4 Finger Touch Start", .fourFingerTouchStart),
            ("4 Finger Long Touch", .fourFingerLongTouch),
            ("4 Finger Tap", .fourFingerTap),
            ("4 Finger Double Tap", .fourFingerDoubleTap),
            ("4 Finger Click", .fourFingerClick),
            ("4 Finger Force Click", .fourFingerForceClick),
            ("4 Finger Click & Hold", .fourFingerClickHold),
            ("4 Finger Swipe Up", .fourFingerSwipeUp),
            ("4 Finger Swipe Down", .fourFingerSwipeDown),
            ("4 Finger Swipe Left", .fourFingerSwipeLeft),
            ("4 Finger Swipe Right", .fourFingerSwipeRight),
            ("4 Finger Pinch In", .fourFingerPinchIn),
            ("4 Finger Pinch Out", .fourFingerPinchOut),
            ("4 Finger Drawing", .fourFingerDrawing),
            ("5 Finger Touch Start", .fiveFingerTouchStart),
            ("5 Finger Long Touch", .fiveFingerLongTouch),
            ("5 Finger Tap", .fiveFingerTap),
            ("5 Finger Click", .fiveFingerClick),
            ("5 Finger Force Click", .fiveFingerForceClick),
            ("5 Finger Swipe Down", .fiveFingerSwipeDown),
            ("5 Finger Swipe Up", .fiveFingerSwipeUp),
            ("5 Finger Swipe Left", .fiveFingerSwipeLeft),
            ("5 Finger Swipe Right", .fiveFingerSwipeRight),
            ("5 Finger Pinch In", .fiveFingerPinchIn),
            ("5 Finger Pinch Out", .fiveFingerPinchOut),
            ("5 Finger Drawing", .fiveFingerDrawing),
            ("5 Finger Touch/Move", .fiveFingerTouchMove),
            ("11 Finger Tap / Whole Hand", .wholeHandTap),
            ("Custom Tap Sequence (4 Fingers)", .customTapSequence),
            ("First Touch With 4 Fingers, Then Release 1 Finger", .firstTouchThenRelease),
        ]

        for (description, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
                triggerClass: "BTTTriggerTypeTouchpadAll",
                type: 999,
                description: "custom",
                descriptionReadOnly: description
            )).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsOfficialTrackpadIDsWithAndWithoutDescriptions() throws {
        let withoutLeft = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: 113, description: ""))
            .rules.first
        let withoutRight = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: 114, description: ""))
            .rules.first
        let withLeft = try BTTGestureImporter.importProfile(
            fromJSON: gestureDescriptionJSON(
                triggerClass: "BTTTriggerTypeTouchpadAll",
                type: 113,
                description: "custom",
                descriptionReadOnly: "TipTap Left (1 Finger Fix)"
            )
        ).rules.first
        let withRight = try BTTGestureImporter.importProfile(
            fromJSON: gestureDescriptionJSON(
                triggerClass: "BTTTriggerTypeTouchpadAll",
                type: 114,
                description: "custom",
                descriptionReadOnly: "TipTap Right (1 Finger Fix)"
            )
        ).rules.first

        #expect(withoutLeft?.gesture == .tipTapLeft)
        #expect(withoutRight?.gesture == .tipTapRight)
        #expect(withLeft?.gesture == .tipTapLeft)
        #expect(withRight?.gesture == .tipTapRight)
    }

    @Test func mapsCurrentOfficialTrackpadIDsAndSkipsScrollOnlyIDs() throws {
        let pairs: [(Int, GestureKind)] = [
            (100, .threeFingerSwipeLeft), (101, .threeFingerSwipeRight),
            (102, .threeFingerSwipeUp), (103, .threeFingerSwipeDown),
            (104, .threeFingerTap), (105, .fourFingerSwipeLeft),
            (106, .fourFingerSwipeRight), (107, .fourFingerSwipeDown),
            (108, .fourFingerSwipeUp), (110, .fourFingerTap),
            (111, .fiveFingerTap), (112, .threeFingerClick),
            (115, .twoFingerPinchIn), (116, .twoFingerPinchOut),
            (117, .rotateLeft), (118, .rotateRight), (121, .fourFingerClick),
            (122, .oneFingerTapUpperLeft), (123, .oneFingerTapUpperRight),
            (124, .oneFingerTapTop), (125, .oneFingerTapBottomLeft),
            (126, .oneFingerTapBottomRight), (127, .oneFingerTapBottom),
            (134, .oneFingerTapLeftSideMiddle), (135, .oneFingerTapRightSideMiddle),
        ]

        for (type, expected) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: type, description: ""))
                .rules.first
            #expect(rule?.gesture == expected)
        }

        #expect(try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: 119, description: "")).rules.isEmpty)
        #expect(try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(type: 120, description: "")).rules.isEmpty)
    }

    @Test func importsTrackpadScrollIDsOnlyWithKnownModifiers() throws {
        let pairs: [(Int, GestureKind)] = [(119, .trackpadScrollUp), (120, .trackpadScrollDown)]

        for (type, expected) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: trackpadJSON(
                    type: type,
                    description: "",
                    requiredModifierKeys: 1_048_576
                )
            ).rules.first
            #expect(rule?.gesture == expected)
            #expect(rule?.requiredModifiers == [.command])
        }

        let unknownMask = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 119,
                description: "",
                requiredModifierKeys: 1
            ))
        let negativeMask = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 120,
                description: "",
                requiredModifierKeys: -1
            ))

        #expect(unknownMask.rules.isEmpty)
        #expect(negativeMask.rules.isEmpty)
    }

    @Test func settingsImportRequiresModifiersForMagicMouseScroll() throws {
        let noModifier = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: magicMouseJSON(
                type: 18,
                description: "Scroll Up"
            ))
        let validModifier = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: magicMouseJSON(
                type: 19,
                description: "Scroll Down",
                extra: "\"BTTRequiredModifierKeys\": 1048576,"
            ))
        let unknownMask = try BTTGestureImporter.importTouchShortcuts(
            fromJSON: magicMouseJSON(
                type: 18,
                description: "Scroll Up",
                extra: "\"BTTRequiredModifierKeys\": 1,"
            ))

        #expect(noModifier.rules.isEmpty)
        #expect(validModifier.rules.count == 1)
        #expect(validModifier.rules.first?.requiredModifiers == [.command])
        #expect(unknownMask.rules.isEmpty)
    }

    @Test func mapsMagicMouseTipSwipeIDsAndRejectsInvalidShortcut() throws {
        let down = try BTTGestureImporter.importProfile(
            fromJSON: magicMouseJSON(
                type: 41,
                description: "TipSwipe Left Finger Down (2 Fingers Fix)"
            )
        ).rules.first
        let up = try BTTGestureImporter.importProfile(
            fromJSON: magicMouseJSON(
                type: 42,
                description: "TipSwipe Left Finger Up (2 Fingers Fix)"
            )
        ).rules.first
        let invalid = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(
                type: 114,
                description: "",
                shortcut: "55,not-a-key"
            ))

        #expect(down?.gesture == .tipSwipeLeftFingerDown)
        #expect(up?.gesture == .tipSwipeLeftFingerUp)
        #expect(invalid.rules.isEmpty)
    }

    @Test func importsOfficialMagicMouseDescriptions() throws {
        let pairs: [(String, GestureKind)] = [
            ("Release Last Finger Regardless of How Many Were Touching Before", .releaseLastFinger),
            ("Release Last Finger After Previous Touch With 1 Finger", .releaseLastFingerAfterOneFinger),
            ("Release Last Finger After Previous Touch With 2 Fingers", .releaseLastFingerAfterTwoFingers),
            ("Release Last Finger After Previous Touch With 3 Fingers", .releaseLastFingerAfterThreeFingers),
            ("Release Last Finger After Previous Touch With 4 Fingers", .releaseLastFingerAfterFourFingers),
            ("Release Last Finger After Previous Touch With 5 Fingers", .releaseLastFingerAfterFiveFingers),
            ("1 Finger Touch Start", .oneFingerTouchStart),
            ("2 Finger Touch Start", .twoFingerTouchStart),
            ("3 Finger Touch Start", .threeFingerTouchStart),
            ("4 Finger Touch Start", .fourFingerTouchStart),
            ("5 Finger Touch Start", .fiveFingerTouchStart),
            ("1 Finger Long Touch", .oneFingerLongTouch),
            ("2 Finger Long Touch", .twoFingerLongTouch),
            ("3 Finger Long Touch", .threeFingerLongTouch),
            ("4 Finger Long Touch", .fourFingerLongTouch),
            ("5 Finger Long Touch", .fiveFingerLongTouch),
            ("1 Finger Circle Clockwise", .oneFingerCircleClockwise),
            ("1 Finger Circle Counter-Clockwise", .oneFingerCircleCounterClockwise),
            ("1 Finger Tap", .oneFingerTap),
            ("1 Finger Tap Left", .magicMouseOneFingerTapLeft),
            ("1 Finger Tap Right", .magicMouseOneFingerTapRight),
            ("1 Finger Middle Click", .magicMouseOneFingerMiddleClick),
            ("1 Finger Tap Middle", .magicMouseOneFingerTapMiddle),
            ("1 Finger Tap Above Apple", .magicMouseOneFingerTapAboveApple),
            ("Scroll Up", .magicMouseScrollUp),
            ("Scroll Down", .magicMouseScrollDown),
            ("1 Finger Swipe Down", .oneFingerSwipeDown),
            ("1 Finger Swipe Up", .oneFingerSwipeUp),
            ("1 Finger Swipe Left", .oneFingerSwipeLeft),
            ("1 Finger Swipe Right", .oneFingerSwipeRight),
            ("2 Finger Tap", .twoFingerTap),
            ("2 Finger Double-Tap", .twoFingerDoubleTap),
            ("2 Finger Click", .twoFingerClick),
            ("2 Finger Swipe Up", .twoFingerSwipeUp),
            ("2 Finger Swipe Down", .twoFingerSwipeDown),
            ("2 Finger Swipe Left", .twoFingerSwipeLeft),
            ("2 Finger Swipe Right", .twoFingerSwipeRight),
            ("Pinch In", .twoFingerPinchIn),
            ("Pinch Out", .twoFingerPinchOut),
            ("TipTap Left (1 Finger Fix)", .tipTapLeft),
            ("TipTap Right (1 Finger Fix)", .tipTapRight),
            ("3 Finger Tap", .threeFingerTap),
            ("3 Finger Double-Tap", .threeFingerDoubleTap),
            ("3 Finger Click", .threeFingerClick),
            ("3 Finger Swipe Up", .threeFingerSwipeUp),
            ("3 Finger Swipe Down", .threeFingerSwipeDown),
            ("3 Finger Swipe Left", .threeFingerSwipeLeft),
            ("3 Finger Swipe Right", .threeFingerSwipeRight),
            ("TipTap Left (2 Fingers Fix)", .tipTapLeftTwoFinger),
            ("TipTap Middle (2 Fingers Fix)", .tipTapMiddle),
            ("TipTap Right (2 Fingers Fix)", .tipTapRightTwoFinger),
            ("TipSwipe Left Finger Up", .tipSwipeLeftFingerUp),
            ("TipSwipe Left Finger Down", .tipSwipeLeftFingerDown),
            ("4 Finger Click", .fourFingerClick),
            ("4 Finger Swipe Up", .fourFingerSwipeUp),
            ("4 Finger Swipe Down", .fourFingerSwipeDown),
            ("4 Finger Swipe Left", .fourFingerSwipeLeft),
            ("4 Finger Swipe Right", .fourFingerSwipeRight),
            ("1 Finger Touch Top", .magicMouseOneFingerTouchTop),
            ("2 Finger Touch Top", .magicMouseTwoFingerTouchTop),
            ("3 Finger Touch Top", .magicMouseThreeFingerTouchTop),
        ]

        for (description, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: gestureDescriptionJSON(
                triggerClass: "BTTTriggerTypeMagicMouse",
                type: 999,
                description: "custom",
                descriptionReadOnly: description
            )).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsOfficialTrackpadIDsWhenUnambiguous() throws {
        let pairs: [(Int, GestureKind)] = [
            (214, .releaseLastFinger),
            (209, .releaseLastFingerAfterOneFinger),
            (210, .releaseLastFingerAfterTwoFingers),
            (211, .releaseLastFingerAfterThreeFingers),
            (212, .releaseLastFingerAfterFourFingers),
            (213, .releaseLastFingerAfterFiveFingers),
            (215, .oneFingerTouchStart),
            (221, .oneFingerLongTouch),
            (226, .oneFingerCircleClockwise),
            (227, .oneFingerCircleCounterClockwise),
            (157, .cornerClickBottomLeft),
            (158, .cornerClickBottomRight),
            (183, .cornerClickTopRight),
            (184, .cornerForceClickTopLeft),
            (185, .cornerForceClickTopRight),
            (186, .cornerForceClickBottomLeft),
            (187, .cornerForceClickBottomRight),
            (207, .oneFingerTap),
            (208, .oneFingerDoubleTap),
            (203, .singleFingerForceClick),
            (100, .threeFingerSwipeLeft),
            (101, .threeFingerSwipeRight),
            (102, .threeFingerSwipeUp),
            (103, .threeFingerSwipeDown),
            (104, .threeFingerTap),
            (105, .fourFingerSwipeLeft),
            (106, .fourFingerSwipeRight),
            (107, .fourFingerSwipeDown),
            (108, .fourFingerSwipeUp),
            (109, .oneFingerTapBottomRight),
            (228, .oneFingerSwipeUpOnLeftEdge),
            (229, .oneFingerSwipeDownOnLeftEdge),
            (230, .oneFingerSwipeUpOnRightEdge),
            (231, .oneFingerSwipeDownOnRightEdge),
            (232, .oneFingerSwipeLeftOnTopEdge),
            (233, .oneFingerSwipeRightOnTopEdge),
            (234, .oneFingerSwipeLeftOnBottomEdge),
            (235, .oneFingerSwipeRightOnBottomEdge),
            (236, .twoFingerSwipeUpOnLeftEdge),
            (237, .twoFingerSwipeDownOnLeftEdge),
            (238, .twoFingerSwipeUpOnRightEdge),
            (239, .twoFingerSwipeDownOnRightEdge),
            (240, .twoFingerSwipeLeftOnTopEdge),
            (241, .twoFingerSwipeRightOnTopEdge),
            (242, .twoFingerSwipeLeftOnBottomEdge),
            (243, .twoFingerSwipeRightOnBottomEdge),
            (216, .twoFingerTouchStart),
            (222, .twoFingerLongTouch),
            (173, .twoFingerTap),
            (179, .twoFingerDoubleTap),
            (174, .twoFingerClick),
            (175, .twoFingerForceClick),
            (176, .twoFingerClickLeftFingerHarder),
            (177, .twoFingerClickRightFingerHarder),
            (178, .twoFingerClickBothFingersSame),
            (180, .twoFingerForceClickLeftFingerHarder),
            (159, .twoFingerSwipeLeft),
            (160, .twoFingerSwipeRight),
            (161, .twoFingerSwipeUp),
            (162, .twoFingerSwipeDown),
            (165, .twoFingerSwipeFromLeftEdge),
            (166, .twoFingerSwipeFromRightEdge),
            (167, .twoFingerSwipeFromTopEdge),
            (168, .twoFingerSwipeFromBottomEdge),
            (121, .fourFingerClick),
            (122, .oneFingerTapUpperLeft),
            (138, .tipTapMiddle),
            (132, .tipTapLeftTwoFinger),
            (133, .tipTapRightTwoFinger),
            (142, .tipSwipeLeftFingerDown),
            (143, .tipSwipeLeftFingerUp),
            (145, .tipSwipeLeftFingerRight),
            (146, .tipSwipeLeftFingerLeft),
            (217, .threeFingerTouchStart),
            (223, .threeFingerLongTouch),
            (110, .fourFingerTap),
            (163, .threeFingerDoubleTap),
            (111, .fiveFingerTap),
            (170, .threeFingerForceClick),
            (188, .threeFingerClickLeftFingerHarder),
            (189, .threeFingerClickMiddleFingerHarder),
            (190, .threeFingerClickRightFingerHarder),
            (191, .threeFingerForceClickLeftFingerHarder),
            (192, .threeFingerForceClickMiddleFingerHarder),
            (193, .threeFingerForceClickRightFingerHarder),
            (112, .threeFingerClick),
            (113, .tipTapLeft),
            (114, .tipTapRight),
            (115, .twoFingerPinchIn),
            (197, .threeFingerPinchIn),
            (198, .threeFingerPinchOut),
            (139, .threeFingerTapBottom),
            (140, .threeFingerTapTop),
            (152, .threeFingerDragging),
            (153, .threeFingerClickSwipeLeft),
            (154, .threeFingerClickSwipeRight),
            (155, .threeFingerClickSwipeUp),
            (156, .threeFingerClickSwipeDown),
            (136, .tipTapLeftThreeFinger),
            (137, .tipTapRightThreeFinger),
            (147, .triangleSwipeTopLeftCorner),
            (148, .triangleSwipeTopRightCorner),
            (149, .triangleSwipeBottomLeftCorner),
            (150, .triangleSwipeBottomRightCorner),
            (204, .threeFingerDrawing),
            (218, .fourFingerTouchStart),
            (224, .fourFingerLongTouch),
            (116, .twoFingerPinchOut),
            (169, .fourFingerDoubleTap),
            (117, .rotateLeft),
            (118, .rotateRight),
            (171, .fourFingerForceClick),
            (123, .oneFingerTapUpperRight),
            (124, .oneFingerTapTop),
            (125, .oneFingerTapBottomLeft),
            (126, .oneFingerTapBottomRight),
            (194, .fourFingerPinchIn),
            (195, .fourFingerPinchOut),
            (205, .fourFingerDrawing),
            (219, .fiveFingerTouchStart),
            (225, .fiveFingerLongTouch),
            (141, .fiveFingerClick),
            (172, .fiveFingerForceClick),
            (130, .fiveFingerSwipeDown),
            (131, .fiveFingerSwipeUp),
            (128, .fiveFingerSwipeLeft),
            (129, .fiveFingerSwipeRight),
            (200, .fiveFingerPinchIn),
            (201, .fiveFingerPinchOut),
            (206, .fiveFingerDrawing),
            (151, .fiveFingerTouchMove),
            (199, .wholeHandTap),
            (164, .customTapSequence),
            (220, .firstTouchThenRelease),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: trackpadJSON(
                type: type,
                description: "custom"
            )).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsOfficialMagicMouseIDsWhenUnambiguous() throws {
        let pairs: [(Int, GestureKind)] = [
            (51, .releaseLastFingerAfterFiveFingers),
            (57, .oneFingerLongTouch),
            (58, .twoFingerLongTouch),
            (59, .threeFingerLongTouch),
            (1, .oneFingerTap),
            (2, .magicMouseOneFingerTapLeft),
            (3, .magicMouseOneFingerTapRight),
            (23, .magicMouseOneFingerMiddleClick),
            (24, .magicMouseOneFingerTapMiddle),
            (32, .magicMouseOneFingerTapAboveApple),
            (18, .magicMouseScrollUp),
            (19, .magicMouseScrollDown),
            (33, .oneFingerSwipeDown),
            (34, .oneFingerSwipeUp),
            (35, .oneFingerSwipeLeft),
            (36, .oneFingerSwipeRight),
            (4, .twoFingerTap),
            (20, .twoFingerClick),
            (7, .twoFingerSwipeUp),
            (8, .twoFingerSwipeDown),
            (5, .twoFingerSwipeLeft),
            (6, .twoFingerSwipeRight),
            (14, .twoFingerPinchIn),
            (15, .twoFingerPinchOut),
            (16, .tipTapLeft),
            (17, .tipTapRight),
            (9, .threeFingerTap),
            (21, .threeFingerClick),
            (13, .threeFingerSwipeUp),
            (12, .threeFingerSwipeDown),
            (10, .threeFingerSwipeLeft),
            (11, .threeFingerSwipeRight),
            (30, .tipTapLeftTwoFinger),
            (37, .tipTapMiddle),
            (31, .tipTapRightTwoFinger),
            (25, .fourFingerClick),
            (27, .fourFingerSwipeUp),
            (26, .fourFingerSwipeDown),
            (28, .fourFingerSwipeLeft),
            (29, .fourFingerSwipeRight),
            (40, .magicMouseOneFingerTouchTop),
            (38, .magicMouseTwoFingerTouchTop),
            (39, .magicMouseThreeFingerTouchTop),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: magicMouseJSON(
                    type: type,
                    description: "custom"
                )
            ).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsMagicMouseNumericGestureIDsWithoutDescriptions() throws {
        let pairs: [(Int, GestureKind)] = [
            (44, .twoFingerDoubleTap),
            (45, .threeFingerDoubleTap),
            (46, .releaseLastFinger),
            (47, .releaseLastFingerAfterOneFinger),
            (48, .releaseLastFingerAfterTwoFingers),
            (49, .releaseLastFingerAfterThreeFingers),
            (50, .releaseLastFingerAfterFourFingers),
            (51, .releaseLastFingerAfterFiveFingers),
            (52, .oneFingerTouchStart),
            (53, .twoFingerTouchStart),
            (54, .threeFingerTouchStart),
            (55, .fourFingerTouchStart),
            (56, .fiveFingerTouchStart),
            (57, .oneFingerLongTouch),
            (58, .twoFingerLongTouch),
            (59, .threeFingerLongTouch),
            (60, .fourFingerLongTouch),
            (61, .fiveFingerLongTouch),
            (62, .oneFingerCircleClockwise),
            (63, .oneFingerCircleCounterClockwise),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: magicMouseJSON(
                    type: type,
                    description: "")
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.touchDevice == .magicMouse)
        }
    }

    @Test func importsAdditionalActionsArray() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: Data("""
        {
          "BTTPresetContent": [{
            "BTTAppName": "Global",
            "BTTAppBundleIdentifier": "BT.G",
            "BTTTriggers": [{
              "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
              "BTTTriggerType": 110,
              "BTTTriggerTypeDescriptionReadOnly": "3 Finger Tap",
              "BTTPredefinedActionType": 366,
              "BTTEnabled": 1,
              "BTTAdditionalActions": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "55,17"
              }, {
                "BTTActionCategory": 3,
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "55,13"
              }]
            }]
          }]
        }
        """.utf8))

        #expect(profile.rules.map(\.gesture) == [.threeFingerTap, .releaseLastFingerAfterThreeFingers])
        #expect(profile.rules.map(\.action) == [.keyboardShortcut([.command, .keyT]), .keyboardShortcut([.command, .keyW])])
    }

    @Test func importsNormalMouseScrollJSONGestures() throws {
        let pairs: [(Int, GestureKind)] = [
            (996, .normalMouseScrollDown),
            (997, .normalMouseScrollUp),
            (998, .normalMouseScrollLeft),
            (999, .normalMouseScrollRight),
        ]

        for (type, kind) in pairs {
            let profile = try BTTGestureImporter.importProfile(fromJSON: normalMouseJSON(type: type))

            #expect(profile.rules.first?.gesture == kind)
            #expect(profile.rules.first?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsNormalMouseFirstScrollActionCategory() throws {
        let pairs: [(Int, GestureKind)] = [
            (996, .normalMouseFirstScrollDown),
            (997, .normalMouseFirstScrollUp),
            (998, .normalMouseFirstScrollLeft),
            (999, .normalMouseFirstScrollRight),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: normalMouseJSON(type: type, actionCategory: 39)
            ).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsNormalMouseButtonScrollComboUsingReadOnlyDescription() throws {
        let scroll = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 12011,
                triggerClass: "BTTTriggerTypeNormalMouse",
                descriptionReadOnly: "Scroll Up + Button 1"
            )
        ).rules.first
        let firstScroll = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 12011,
                triggerClass: "BTTTriggerTypeNormalMouse",
                descriptionReadOnly: "Scroll Up + Button 1",
                actionCategory: 39
            )
        ).rules.first

        #expect(scroll?.gesture == .normalMouseScrollUp)
        #expect(scroll?.configuration?.mouseButtonNumber == 1)
        #expect(firstScroll?.gesture == .normalMouseFirstScrollUp)
        #expect(firstScroll?.configuration?.mouseButtonNumber == 1)
    }

    @Test func importsNormalMouseButtonScrollComboUsingOfficialButtonNames() throws {
        let middle = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 12011,
                descriptionReadOnly: "Scroll Down + Middle Mouse Button"
            )
        ).rules.first
        let left = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 12011,
                descriptionReadOnly: "Scroll Right + Left Click"
            )
        ).rules.first

        #expect(middle?.gesture == .normalMouseScrollDown)
        #expect(middle?.configuration?.mouseButtonNumber == 2)
        #expect(left?.gesture == .normalMouseScrollRight)
        #expect(left?.configuration?.mouseButtonNumber == 0)
    }

    @Test func importsNormalMouseButtonComboUsingReadOnlyDescription() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 14034,
                triggerClass: "BTTTriggerTypeNormalMouse",
                descriptionReadOnly: "Button 3 + Button 4"
            )
        ).rules.first

        #expect(rule?.gesture == .normalMouseButtonCombo)
        #expect(rule?.configuration?.mouseButtonNumbers == [3, 4])
    }

    @Test func importsNormalMouseButtonComboUsingOfficialButtonNames() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(
                type: 14034,
                descriptionReadOnly: "Left Click + Right Click + Middle Mouse Button"
            )
        ).rules.first

        #expect(rule?.gesture == .normalMouseButtonCombo)
        #expect(rule?.configuration?.mouseButtonNumbers == [0, 1, 2])
    }

    @Test func importsNormalMouseButtonJSONGestures() throws {
        let pairs: [(Int, GestureKind, Int)] = [
            (1000, .normalMouseClick, 0),
            (1003, .normalMouseClick, 3),
            (1123, .normalMouseDoubleClick, 23),
            (1202, .normalMouseTripleClick, 2),
            (1323, .normalMouseQuadrupleClick, 23),
        ]

        for (type, kind, button) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: normalMouseJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.mouseButtonNumber == button)
        }
    }

    @Test func importsOfficialNormalMouseButtonIDRanges() throws {
        let ranges: [(base: Int, gesture: GestureKind)] = [
            (1000, .normalMouseClick),
            (1100, .normalMouseDoubleClick),
            (1200, .normalMouseTripleClick),
            (1300, .normalMouseQuadrupleClick),
        ]

        for (base, gesture) in ranges {
            for button in 0...23 {
                let rule = try BTTGestureImporter.importProfile(
                    fromJSON: normalMouseJSON(type: base + button)
                ).rules.first

                #expect(rule?.gesture == gesture)
                #expect(rule?.configuration?.mouseButtonNumber == button)
            }
        }
    }

    @Test func importsNormalMouseLegacyTriggerClassAlias() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: normalMouseJSON(type: 1003, triggerClass: "BTTTriggerTypeNormalMouse")
        ).rules.first

        #expect(rule?.gesture == .normalMouseClick)
        #expect(rule?.configuration?.mouseButtonNumber == 3)
    }

    @Test func importsNormalMouseDragActionCategories() throws {
        let pairs: [(Int, GestureKind)] = [
            (21, .normalMouseDragDown),
            (22, .normalMouseDragUp),
            (23, .normalMouseDragLeft),
            (24, .normalMouseDragRight),
            (25, .normalMouseDragDownContinuous),
            (26, .normalMouseDragUpContinuous),
            (27, .normalMouseDragLeftContinuous),
            (28, .normalMouseDragRightContinuous),
        ]

        for (category, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: normalMouseJSON(type: 1003, actionCategory: category)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.mouseButtonNumber == 3)
        }
    }

    @Test func importsNormalMousePressReleaseActionCategories() throws {
        let pairs: [(Int, GestureKind)] = [
            (2, .normalMouseLongPress),
            (31, .normalMouseButtonRelease),
            (32, .normalMouseButtonQuickRelease),
            (33, .normalMouseButtonReleaseAfterLongPress),
        ]

        for (category, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: normalMouseJSON(type: 1003, actionCategory: category)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.mouseButtonNumber == 3)
        }
    }

    @Test func importsNormalMouseTouchReleaseAliasAsButtonRelease() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 1003,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryTouchRelease")
        ).rules.first

        #expect(rule?.gesture == .normalMouseButtonRelease)
        #expect(rule?.configuration?.mouseButtonNumber == 3)
    }

    @Test func importsNormalMouseShortReleaseCategoryAliases() throws {
        let quick = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 1003,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryQuickRelease")
        ).rules.first
        let long = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 1003,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryReleaseAfterLongPress")
        ).rules.first

        #expect(quick?.gesture == .normalMouseButtonQuickRelease)
        #expect(long?.gesture == .normalMouseButtonReleaseAfterLongPress)
    }

    @Test func importsNormalMouseDedicatedFirstScrollAndDragCategories() throws {
        let firstScroll = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 997,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryFirstScroll")
        ).rules.first
        let dragLeft = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 1003,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryDragLeft")
        ).rules.first

        #expect(firstScroll?.gesture == .normalMouseFirstScrollUp)
        #expect(dragLeft?.gesture == .normalMouseDragLeft)
        #expect(dragLeft?.configuration?.mouseButtonNumber == 3)
    }

    @Test func importsNormalMouseScrollModifierBlockHorizontal() throws {
        let profile = try BTTGestureImporter.importProfile(fromJSON: scrollModifierJSON(
            type: 1329,
            description: "Scroll Modifier: Block Horizontal Scrolling",
            requiredKeys: 131072
        ))

        #expect(profile.rules.isEmpty)
        #expect(profile.scrollModifiers == [
            ScrollModifierRule(appName: "Global",
                               appBundleID: "BT.G",
                               modifier: .blockHorizontal,
                               requiredModifiers: [.shift]),
        ])
    }

    @Test func importsDedicatedPressDownCategoryAsStandardGesture() throws {
        let normalMouse = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeMouse",
                                            triggerType: 1003,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryPressDown")
        ).rules.first
        let trackpad = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeTouchpadAll",
                                            triggerType: 110,
                                            description: "3 Finger Tap",
                                            categoryKey: "BTTActionCategoryPressDown")
        ).rules.first

        #expect(normalMouse?.gesture == .normalMouseClick)
        #expect(normalMouse?.configuration?.mouseButtonNumber == 3)
        #expect(trackpad?.gesture == .threeFingerTap)
    }

    @Test func importsTouchBarSwipeJSONGestures() throws {
        let pairs: [(Int, GestureKind)] = [
            (676, .touchBarOneFingerSwipeLeft),
            (677, .touchBarOneFingerSwipeRight),
            (644, .touchBarTwoFingerSwipeLeft),
            (645, .touchBarTwoFingerSwipeRight),
            (646, .touchBarThreeFingerSwipeLeft),
            (647, .touchBarThreeFingerSwipeRight),
            (648, .touchBarFourFingerSwipeLeft),
            (649, .touchBarFourFingerSwipeRight),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: touchBarJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsTouchBarItemJSONTriggers() throws {
        for type in [629, 630, 631, 632, 633, 635, 636, 637, 638, 639, 640, 642, 650, 651, 652, 653, 656, 657, 658, 659, 668, 690] {
            let rule = try BTTGestureImporter.importProfile(fromJSON: touchBarJSON(type: type)).rules.first

            #expect(rule?.gesture == .touchBarItem)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsTouchBarTrackpadClassSwipeJSONGestures() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: trackpadJSON(type: 644,
                                   description: "Two Finger Swipe Left",
                                   triggerClass: "BTTTriggerTypeTouchBarTrackpad")
        ).rules.first

        #expect(rule?.gesture == .touchBarTwoFingerSwipeLeft)
    }

    @Test func importsStreamDeckJSONInputs() throws {
        let pairs: [(Int, GestureKind)] = [
            (719, .streamDeckButton),
            (744, .streamDeckTouchLCD),
            (745, .streamDeckDial1RotateLeft),
            (746, .streamDeckDial2RotateLeft),
            (747, .streamDeckDial3RotateLeft),
            (748, .streamDeckDial4RotateLeft),
            (749, .streamDeckDial1RotateRight),
            (750, .streamDeckDial2RotateRight),
            (751, .streamDeckDial3RotateRight),
            (752, .streamDeckDial4RotateRight),
            (753, .streamDeckDial1Press),
            (754, .streamDeckDial2Press),
            (755, .streamDeckDial3Press),
            (756, .streamDeckDial4Press),
            (757, .streamDeckDial1DoublePress),
            (758, .streamDeckDial2DoublePress),
            (759, .streamDeckDial3DoublePress),
            (760, .streamDeckDial4DoublePress),
            (761, .streamDeckDockSwipeToLeftHalf),
            (762, .streamDeckDockSwipeToRightHalf),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: streamDeckJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsStreamDeckButtonLikeJSONItems() throws {
        for type in [720, 721, 722, 723, 724, 725, 726, 727, 728, 729, 730, 731, 732, 735, 790] {
            let rule = try BTTGestureImporter.importProfile(fromJSON: streamDeckJSON(type: type)).rules.first

            #expect(rule?.gesture == .streamDeckButton)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsStreamDeckTriggerConfiguration() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: streamDeckConfiguredJSON()).rules

        #expect(rules.map(\.gesture) == [.streamDeckButton, .streamDeckButton, .streamDeckDial1RotateLeft])
        #expect(rules[0].configuration?.streamDeckTrigger == StreamDeckTrigger(
            gesture: .streamDeckButton,
            phase: .standard,
            uuid: "deck-1",
            name: "Build",
            deviceSerial: "SN-1",
            row: 2,
            column: 3
        ))
        #expect(rules[1].configuration?.streamDeckTrigger?.phase == .longPress)
        #expect(rules[2].configuration?.streamDeckTrigger?.gesture == .streamDeckDial1RotateLeft)
    }

    @Test func importsMIDIAndGenericDeviceJSONTriggers() throws {
        let pairs: [(String, Int, GestureKind)] = [
            ("BTTTriggerTypeMIDI", 650, .midiTrigger),
            ("BTTTriggerTypeGenericDevice", 763, .genericDeviceAnalyzer),
            ("BTTTriggerTypeGenericDevice", 764, .genericDeviceTrigger),
            ("BTTTriggerTypeGenericDevice", 765, .genericDeviceCommand),
        ]

        for (triggerClass, type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: inputDeviceJSON(triggerClass: triggerClass, type: type)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsNotchBarAndFloatingMenuJSONItems() throws {
        let pairs: [(String, Int, GestureKind)] = [
            ("BTTTriggerTypeNotchBar", 696, .notchBarItem),
            ("BTTTriggerTypeNotchBar", 743, .notchBarItem),
            ("BTTTriggerTypeFloatingMenu", 773, .floatingMenuItem),
            ("BTTTriggerTypeFloatingMenu", 775, .floatingMenuItem),
        ]

        for (triggerClass, type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: inputDeviceJSON(triggerClass: triggerClass, type: type)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsSurfaceItemTriggerConfiguration() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: surfaceItemTriggersJSON()).rules

        #expect(rules.map(\.gesture) == [.notchBarItem, .floatingMenuItem])
        #expect(rules.map { $0.configuration?.surfaceItemTrigger?.surface } == [.notchBar, .floatingMenu])
        #expect(rules.map { $0.configuration?.surfaceItemTrigger?.uuid } == ["notch-1", "menu-1"])
        #expect(rules.map { $0.configuration?.surfaceItemTrigger?.name } == ["Weather", "Open"])
    }

    @Test func importsTouchBarItemTriggerConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: touchBarItemTriggerJSON()).rules.first

        #expect(rule?.gesture == .touchBarItem)
        #expect(rule?.configuration?.surfaceItemTrigger == SurfaceItemTrigger(
            surface: .touchBar,
            uuid: "touch-1",
            name: "Build"
        ))
    }

    @Test func importsKeyboardShortcutAndKeySequenceTriggers() throws {
        let shortcut = try BTTGestureImporter.importProfile(fromJSON: keyboardShortcutJSON()).rules.first
        let sequence = try BTTGestureImporter.importProfile(fromJSON: keySequenceJSON()).rules.first

        #expect(shortcut?.gesture == .keyboardShortcutTrigger)
        #expect(shortcut?.configuration?.keyboardShortcutTrigger == KeyboardShortcutTrigger(keys: [.command, .space],
                                                                                           triggerOnDown: false,
                                                                                           minHoldTime: 0.2,
                                                                                           maxHoldTime: 1.0))
        #expect(sequence?.gesture == .keySequence)
        #expect(sequence?.configuration?.keySequenceTrigger == KeySequenceTrigger(keys: [.shift, .shift, .shift],
                                                                                 deleteTypedCharacters: 0))
    }

    @Test func importsLowLevelKeyRemapTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: keyRemapJSON()).rules.first

        #expect(rule?.gesture == .keyRemap)
        #expect(rule?.configuration?.keyRemapTrigger == KeyRemapTrigger(from: .rightShift,
                                                                        to: .forwardDelete,
                                                                        keyboardIdentifier: "Built-In Keyboard"))
    }

    @Test func importsScreenCornerAndEdgeTriggers() throws {
        let pairs: [(Int, GestureKind)] = [
            (609, .mouseToTopLeftCorner),
            (610, .mouseToTopRightCorner),
            (611, .mouseToBottomLeftCorner),
            (612, .mouseToBottomRightCorner),
            (664, .mouseAwayFromTopLeftCorner),
            (665, .mouseAwayFromTopRightCorner),
            (666, .mouseAwayFromBottomLeftCorner),
            (667, .mouseAwayFromBottomRightCorner),
            (768, .mouseToLeftScreenEdge),
            (770, .mouseToRightScreenEdge),
            (660, .mouseToBottomScreenEdge),
            (661, .mouseToTopScreenEdge),
            (769, .mouseAwayFromLeftScreenEdge),
            (771, .mouseAwayFromRightScreenEdge),
            (662, .mouseAwayFromBottomScreenEdge),
            (663, .mouseAwayFromTopScreenEdge),
        ]
        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: inputDeviceJSON(triggerClass: "BTTTriggerTypeOtherTriggers", type: type)
            ).rules.first
            #expect(rule?.gesture == kind)
        }

        let profile = try BTTGestureImporter.importProfile(fromJSON: screenPointerJSON())

        #expect(profile.rules.map(\.gesture) == [
            .mouseToTopLeftCorner,
            .mouseAwayFromTopLeftCorner,
            .mouseToRightScreenEdge,
            .mouseAwayFromBottomScreenEdge,
        ])
        #expect(profile.rules.first?.configuration?.screenPointerTrigger == ScreenPointerTrigger(
            target: .topLeftCorner,
            phase: .enter,
            repeatDelay: 0.25,
            allowDragging: true
        ))
    }

    @Test func importsWindowPointerTriggers() throws {
        let pairs: [(Int, GestureKind, WindowPointerTrigger)] = [
            (600, .doubleClickWindowTitlebar, WindowPointerTrigger(target: .titlebar, click: .doubleLeft)),
            (613, .doubleClickMacMenubar, WindowPointerTrigger(target: .menuBar, click: .doubleLeft)),
            (622, .leftClickRedWindowButton, WindowPointerTrigger(target: .redWindowButton, click: .left)),
            (621, .leftClickOrangeWindowButton, WindowPointerTrigger(target: .orangeWindowButton, click: .left)),
            (615, .leftClickGreenWindowButton, WindowPointerTrigger(target: .greenWindowButton, click: .left)),
            (623, .leftClickFullScreenButton, WindowPointerTrigger(target: .fullScreenButton, click: .left)),
            (601, .rightClickRedWindowButton, WindowPointerTrigger(target: .redWindowButton, click: .right)),
            (602, .rightClickOrangeWindowButton, WindowPointerTrigger(target: .orangeWindowButton, click: .right)),
            (603, .rightClickGreenWindowButton, WindowPointerTrigger(target: .greenWindowButton, click: .right)),
            (614, .rightClickFullScreenButton, WindowPointerTrigger(target: .fullScreenButton, click: .right)),
            (626, .otherClickRedWindowButton, WindowPointerTrigger(target: .redWindowButton, click: .other)),
            (625, .otherClickOrangeWindowButton, WindowPointerTrigger(target: .orangeWindowButton, click: .other)),
            (628, .otherClickGreenWindowButton, WindowPointerTrigger(target: .greenWindowButton, click: .other)),
            (627, .otherClickFullScreenButton, WindowPointerTrigger(target: .fullScreenButton, click: .other)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: inputDeviceJSON(triggerClass: "BTTTriggerTypeOtherTriggers", type: type)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.windowPointerTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsNotchInteractionTriggers() throws {
        let pairs: [(Int, GestureKind, NotchPointerTrigger)] = [
            (691, .clickNotch, NotchPointerTrigger(kind: .click)),
            (692, .doubleClickNotch, NotchPointerTrigger(kind: .doubleClick)),
            (695, .rightClickNotch, NotchPointerTrigger(kind: .rightClick)),
            (693, .moveMouseToNotch, NotchPointerTrigger(kind: .moveToNotch)),
            (694, .moveMouseAwayFromNotch, NotchPointerTrigger(kind: .moveAwayFromNotch)),
            (705, .moveMouseAwayFromNotchAndMenubar, NotchPointerTrigger(kind: .moveAwayFromNotchAndMenubar)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: inputDeviceJSON(triggerClass: "BTTTriggerTypeOtherTriggers", type: type)
            ).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.notchPointerTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsSensorJSONTriggers() throws {
        let pairs: [(Int, GestureKind)] = [
            (780, .ambientLightBelow),
            (781, .ambientLightAbove),
            (782, .ambientLightAbruptChange),
            (816, .lidAngleBelow),
            (817, .lidAngleAbove),
            (818, .lidAngleAbruptChange),
            (838, .accelerometerXAbove),
            (839, .accelerometerXBelow),
            (840, .accelerometerYAbove),
            (841, .accelerometerYBelow),
            (842, .accelerometerZAbove),
            (843, .accelerometerZBelow),
            (844, .accelerometerShake),
            (845, .accelerometerLightTap),
            (846, .accelerometerKnock),
            (847, .accelerometerHardHit),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: sensorJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsBatteryJSONTriggers() throws {
        let pairs: [(Int, GestureKind, BatteryTrigger)] = [
            (706, .batteryBelow, BatteryTrigger(kind: .below, threshold: 20)),
            (707, .batteryAbove, BatteryTrigger(kind: .above, threshold: 80)),
            (798, .batteryConnectedToAC, BatteryTrigger(kind: .connectedToAC)),
            (799, .batteryRunningOnBattery, BatteryTrigger(kind: .runningOnBattery)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: batteryJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.batteryTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsWiFiJSONTriggers() throws {
        let pairs: [(Int, GestureKind, WiFiTrigger)] = [
            (688, .wifiDidConnect, WiFiTrigger(kind: .connected, ssid: "Studio")),
            (689, .wifiDidDisconnect, WiFiTrigger(kind: .disconnected, ssid: "Studio")),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: wifiJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.wifiTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsApplicationAndWindowEventTriggers() throws {
        let pairs: [(Int, GestureKind, ApplicationEventTrigger)] = [
            (670, .appDidLaunch, ApplicationEventTrigger(kind: .appDidLaunch, appPath: "/Applications/Safari.app")),
            (671, .appDidActivate, ApplicationEventTrigger(kind: .appDidActivate, appPath: "/Applications/Safari.app")),
            (672, .appDidDeactivate, ApplicationEventTrigger(kind: .appDidDeactivate, appPath: "/Applications/Safari.app")),
            (673, .appDidTerminate, ApplicationEventTrigger(kind: .appDidTerminate, appPath: "/Applications/Safari.app")),
            (604, .switchToApplication, ApplicationEventTrigger(kind: .switchToApplication)),
            (779, .appDidChange, ApplicationEventTrigger(kind: .appDidChange)),
            (784, .focusedWindowDidChange, ApplicationEventTrigger(kind: .focusedWindowDidChange)),
            (804, .focusedWindowOrTitleDidChange, ApplicationEventTrigger(kind: .focusedWindowOrTitleDidChange)),
            (608, .switchToWindow, ApplicationEventTrigger(kind: .switchToWindow)),
            (822, .specificAppDidCreateWindow, ApplicationEventTrigger(kind: .specificAppDidCreateWindow)),
            (823, .specificAppDidDestroyWindow, ApplicationEventTrigger(kind: .specificAppDidDestroyWindow)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: applicationEventJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.applicationEventTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsSystemEventTriggers() throws {
        let pairs: [(Int, GestureKind, SystemEventTrigger)] = [
            (605, .beforeMacGoesToSleep, SystemEventTrigger(kind: .beforeMacGoesToSleep)),
            (606, .afterMacWakesFromSleep, SystemEventTrigger(kind: .afterMacWakesFromSleep)),
            (683, .didCloseLid, SystemEventTrigger(kind: .didCloseLid)),
            (684, .didOpenLid, SystemEventTrigger(kind: .didOpenLid)),
            (738, .didLockScreen, SystemEventTrigger(kind: .didLockScreen)),
            (739, .didUnlockScreen, SystemEventTrigger(kind: .didUnlockScreen)),
            (736, .didStartScreenSaver, SystemEventTrigger(kind: .didStartScreenSaver)),
            (737, .didStopScreenSaver, SystemEventTrigger(kind: .didStopScreenSaver)),
            (815, .activeSpaceDidChange, SystemEventTrigger(kind: .activeSpaceDidChange)),
            (824, .spotlightDidShow, SystemEventTrigger(kind: .spotlightDidShow)),
            (825, .spotlightDidHide, SystemEventTrigger(kind: .spotlightDidHide)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: systemEventJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.systemEventTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsDisplayTriggers() throws {
        let pairs: [(Int, GestureKind, DisplayTrigger)] = [
            (792, .screenDidConnect, DisplayTrigger(kind: .connected, namePattern: "Studio.*")),
            (793, .screenDidDisconnect, DisplayTrigger(kind: .disconnected, namePattern: "Studio.*")),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: displayJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.displayTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsUSBDeviceTriggers() throws {
        let pairs: [(Int, GestureKind, USBDeviceTrigger)] = [
            (785, .usbDeviceDidConnect, USBDeviceTrigger(kind: .connected,
                                                         namePattern: "YubiKey.*",
                                                         serial: "abc123",
                                                         vendorID: 0x1050,
                                                         productID: 0x0407)),
            (786, .usbDeviceDidDisconnect, USBDeviceTrigger(kind: .disconnected,
                                                            namePattern: "YubiKey.*",
                                                            serial: "abc123",
                                                            vendorID: 0x1050,
                                                            productID: 0x0407)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: usbDeviceJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.usbDeviceTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsBluetoothDeviceTriggers() throws {
        let pairs: [(Int, GestureKind, BluetoothDeviceTrigger)] = [
            (787, .bluetoothDeviceDidConnect, BluetoothDeviceTrigger(kind: .connected,
                                                                     namePattern: "Magic.*",
                                                                     serial: "aa-bb-cc",
                                                                     vendorID: 76,
                                                                     productID: 613)),
            (788, .bluetoothDeviceDidDisconnect, BluetoothDeviceTrigger(kind: .disconnected,
                                                                        namePattern: "Magic.*",
                                                                        serial: "aa-bb-cc",
                                                                        vendorID: 76,
                                                                        productID: 613)),
        ]

        for (type, kind, trigger) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: bluetoothDeviceJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.bluetoothDeviceTrigger == trigger)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsBLEProximityTriggers() throws {
        let pairs: [(Int, GestureKind, BLEProximityTriggerKind)] = [
            (616, .bluetoothLEDeviceCameClose, .comeClose),
            (617, .bluetoothLEDeviceWentAway, .goAway),
            (618, .bluetoothLEDeviceOutOfRange, .outOfRange),
            (619, .bluetoothLEDeviceInRangeAgain, .inRangeAgain),
        ]

        for (type, kind, triggerKind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: bleProximityJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.configuration?.bleProximityTrigger == BLEProximityTrigger(kind: triggerKind,
                                                                                    identifier: "beacon-uuid",
                                                                                    namePattern: "Desk Beacon",
                                                                                    nearRSSI: -69,
                                                                                    awayRSSI: -75,
                                                                                    outOfRangeTimeout: 15))
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsDistributedNotificationTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: distributedNotificationJSON()).rules.first

        #expect(rule?.gesture == .receivedDistributedNotification)
        #expect(rule?.configuration?.distributedNotificationTrigger == DistributedNotificationTrigger(name: "com.example.changed"))
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsFileChangeTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: fileChangeJSON()).rules.first

        #expect(rule?.gesture == .fileDidChange)
        #expect(rule?.configuration?.fileChangeTrigger == FileChangeTrigger(paths: ["/Users/me/Documents", "/Users/me/Desktop"],
                                                                            kind: .fileModified))
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsInputSourceChangedTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: inputSourceJSON()).rules.first

        #expect(rule?.gesture == .inputSourceChanged)
        #expect(rule?.configuration?.inputSourceTrigger == InputSourceTrigger(name: "ABC"))
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsDidOpenURLTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: didOpenURLJSON()).rules.first

        #expect(rule?.gesture == .didOpenURL)
        #expect(rule?.configuration?.didOpenURLTrigger == DidOpenURLTrigger(pattern: "https://*.example.com/*"))
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsOtherDataTriggers() throws {
        let cases: [(Int, GestureKind, DataTriggerKind)] = [
            (806, .textSelectionDidChange, .textSelectionDidChange),
            (783, .clipboardContentsChanged, .clipboardContentsChanged),
            (820, .clipboardManagerDidAddItem, .clipboardManagerDidAddItem),
        ]

        for (type, gesture, kind) in cases {
            let rule = try BTTGestureImporter.importProfile(fromJSON: dataTriggerJSON(type: type)).rules.first

            #expect(rule?.gesture == gesture)
            #expect(rule?.configuration?.dataTrigger == DataTrigger(kind: kind))
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsVariableTriggers() throws {
        let variable = try BTTGestureImporter.importProfile(fromJSON: variableTriggerJSON(type: 789,
                                                                                          name: "mode")).rules.first
        let dynamic = try BTTGestureImporter.importProfile(fromJSON: variableTriggerJSON(type: 766,
                                                                                         name: "dynamic_now")).rules.first

        #expect(variable?.gesture == .variableValueChanged)
        #expect(variable?.configuration?.variableTrigger == VariableTrigger(kind: .variableValueChanged, name: "mode"))
        #expect(dynamic?.gesture == .dynamicJSVariable)
        #expect(dynamic?.configuration?.variableTrigger == VariableTrigger(kind: .dynamicJSVariable, name: "dynamic_now"))
    }

    @Test func importsAudioDeviceTriggers() throws {
        let output = try BTTGestureImporter.importProfile(fromJSON: audioDeviceJSON(type: 833)).rules.first
        let input = try BTTGestureImporter.importProfile(fromJSON: audioDeviceJSON(type: 834)).rules.first

        #expect(output?.gesture == .audioOutputChanged)
        #expect(output?.configuration?.audioDeviceTrigger == AudioDeviceTrigger(kind: .outputChanged))
        #expect(input?.gesture == .audioInputChanged)
        #expect(input?.configuration?.audioDeviceTrigger == AudioDeviceTrigger(kind: .inputChanged))
    }

    @Test func importsPowerModeTrigger() throws {
        let lowPower = try BTTGestureImporter.importProfile(fromJSON: powerModeJSON(mode: "low-power")).rules.first
        let all = try BTTGestureImporter.importProfile(fromJSON: powerModeJSON(mode: "all")).rules.first
        let missingConfig = try BTTGestureImporter.importProfile(fromJSON: powerModeJSON(mode: nil)).rules.first

        #expect(lowPower?.gesture == .powerModeDidChange)
        #expect(lowPower?.configuration?.powerModeTrigger == PowerModeTrigger(mode: .lowPower))
        #expect(all?.configuration?.powerModeTrigger == PowerModeTrigger(mode: .all))
        #expect(missingConfig?.configuration?.powerModeTrigger == PowerModeTrigger(mode: .all))
    }

    @Test func importsNotificationTriggers() throws {
        let workspace = try BTTGestureImporter.importProfile(fromJSON: notificationTriggerJSON(type: 669)).rules.first
        let userNotification = try BTTGestureImporter.importProfile(fromJSON: notificationTriggerJSON(type: 811)).rules.first

        #expect(workspace?.gesture == .receivedWorkspaceNotification)
        #expect(workspace?.configuration?.notificationTrigger == NotificationTrigger(kind: .workspaceNotification))
        #expect(userNotification?.gesture == .userNotificationDidShow)
        #expect(userNotification?.configuration?.notificationTrigger == NotificationTrigger(kind: .userNotificationDidShow))
    }

    @Test func importsScriptConditionTriggers() throws {
        let script = try BTTGestureImporter.importProfile(fromJSON: scriptOutputChangedJSON()).rules.first
        let condition = try BTTGestureImporter.importProfile(fromJSON: advancedConditionChangedJSON()).rules.first

        #expect(script?.gesture == .scriptOutputChanged)
        #expect(script?.configuration?.scriptConditionTrigger == ScriptConditionTrigger(
            kind: .scriptOutputChanged,
            script: "Application('System Events').processes.length",
            checkInterval: 3,
            triggerForInitialValue: true
        ))
        #expect(condition?.gesture == .advancedTriggerConditionChanged)
        #expect(condition?.configuration?.scriptConditionTrigger == ScriptConditionTrigger(
            kind: .advancedTriggerConditionChanged,
            conditionData: "base64-predicate",
            conditionDescription: "Frontmost app is Safari",
            checkInterval: 5,
            triggerForInitialValue: false
        ))
    }

    @Test func importsDateTimeTriggers() throws {
        let daily = try BTTGestureImporter.importProfile(fromJSON: dateTimeJSON(configuration: """
        {"BTTTimedWeekday":"","BTTTimedDay":"*","BTTTimedHour":"10","BTTTimedMinute":0,"BTTTimedSecond":"0","BTTTimedWhenToTrigger":1,"BTTTimedMonth":"*","BTTTimedYear":""}
        """)).rules.first
        let interval = try BTTGestureImporter.importProfile(fromJSON: dateTimeJSON(configuration: """
        {"BTTTimedWhenToTrigger":0,"BTTTimedRepeatEveryXSeconds":"30"}
        """)).rules.first
        let cron = try BTTGestureImporter.importProfile(fromJSON: dateTimeJSON(configuration: """
        {"BTTTimedWhenToTrigger":0,"BTTTimedRepeatEveryXSeconds":"0 15 9 * * 1-5"}
        """)).rules.first

        #expect(daily?.gesture == .dateTimeBased)
        #expect(daily?.configuration?.dateTimeTrigger == DateTimeTrigger(hour: [10], minute: [0], second: [0]))
        #expect(interval?.configuration?.dateTimeTrigger == DateTimeTrigger(repeatInterval: 30))
        #expect(cron?.configuration?.dateTimeTrigger == DateTimeTrigger(weekday: [1, 2, 3, 4, 5],
                                                                        hour: [9],
                                                                        minute: [15],
                                                                        second: [0]))
    }

    @Test func importsLaunchOnMachineTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: machineTriggerJSON()).rules.first

        #expect(rule?.gesture == .launchOnMachine)
        #expect(rule?.configuration?.machineTrigger == MachineTrigger(serialNumber: "C02TEST12345"))
        #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
    }

    @Test func importsConditionalActivationGroupTriggers() throws {
        let activated = try BTTGestureImporter.importProfile(fromJSON: conditionalActivationJSON(type: 654)).rules.first
        let deactivated = try BTTGestureImporter.importProfile(fromJSON: conditionalActivationJSON(type: 655)).rules.first

        #expect(activated?.gesture == .conditionalActivationGroupActivated)
        #expect(activated?.configuration?.conditionalActivationTrigger == ConditionalActivationTrigger(
            kind: .activated,
            name: "Work"
        ))
        #expect(deactivated?.gesture == .conditionalActivationGroupDeactivated)
        #expect(deactivated?.configuration?.conditionalActivationTrigger == ConditionalActivationTrigger(
            kind: .deactivated,
            name: "Work"
        ))
    }

    @Test func importsBTTMobileTriggers() throws {
        let connected = try BTTGestureImporter.importProfile(fromJSON: bttMobileJSON(type: 808)).rules.first
        let disconnected = try BTTGestureImporter.importProfile(fromJSON: bttMobileJSON(type: 809)).rules.first

        #expect(connected?.gesture == .bttMobileAppDidConnect)
        #expect(connected?.configuration?.bttMobileTrigger == BTTMobileTrigger(
            kind: .connected,
            deviceName: nil
        ))
        #expect(disconnected?.gesture == .bttMobileAppDidDisconnect)
        #expect(disconnected?.configuration?.bttMobileTrigger == BTTMobileTrigger(
            kind: .disconnected,
            deviceName: nil
        ))
    }

    @Test func importsDockIconTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: dockIconJSON()).rules.first

        #expect(rule?.gesture == .dockIcon)
        #expect(rule?.configuration?.dockIconTrigger == DockIconTrigger())
        #expect(rule?.action == .keyboardShortcut([.command, .keyD]))
    }

    @Test func importsFinderContextMenuTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: finderContextMenuJSON()).rules.first

        #expect(rule?.gesture == .finderContextMenu)
        #expect(rule?.configuration?.finderContextMenuTrigger == FinderContextMenuTrigger(
            triggeredUUID: "MENU-UUID-1"
        ))
        #expect(rule?.action == .keyboardShortcut([.command, .keyF]))
    }

    @Test func importsInputTextTrigger() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: inputTextJSON()).rules.first

        #expect(rule?.gesture == .inputTextReceived)
        #expect(rule?.configuration?.inputTextTrigger == InputTextTrigger())
        #expect(rule?.action == .keyboardShortcut([.command, .keyI]))
    }

    @Test func importsLogitechCraftCrownActionCategories() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: logitechCraftCrownJSON()).rules

        #expect(rules.map(\.gesture) == [
            .logitechCraftCrownTap,
            .logitechCraftCrownRotateLeftSmooth,
            .logitechCraftCrownRotateRightRatchet,
            .logitechCraftCrownPressDown,
            .logitechCraftCrownPressUp,
        ])
        #expect(rules.map { $0.configuration?.logitechCraftCrownTrigger?.phase } == [
            .tap,
            .rotateLeftSmooth,
            .rotateRightRatchet,
            .pressDown,
            .pressUp,
        ])
    }

    @Test func importsLogitechCraftCrownNamedCategoryKeys() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: logitechCraftCrownNamedCategoryJSON()).rules

        #expect(rules.map(\.gesture) == [
            .logitechCraftCrownRotateRightSmooth,
            .logitechCraftCrownPressUp,
        ])
    }

    @Test func importsTriggerPlugin() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: triggerPluginJSON()).rules.first

        #expect(rule?.gesture == .triggerPlugin)
        #expect(rule?.configuration?.triggerPlugin == TriggerPluginTrigger(
            pluginIdentifier: "com.example.watch",
            pluginVariables: ["plugin_var_watchPath": "~/Desktop"]
        ))
        #expect(rule?.action == .keyboardShortcut([.command, .keyP]))
    }

    @Test func importsAITriggers() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: aiTriggersJSON()).rules

        #expect(rules.map(\.gesture) == [
            .helloAIAssistant,
            .scheduledAITrigger,
            .helloAICustomSkill,
            .helloAIConfigurationAssistant,
            .customAIAgent,
            .customAIContext,
        ])
        #expect(rules.map { $0.configuration?.aiTrigger?.kind } == [
            .assistant,
            .scheduled,
            .customSkill,
            .configurationAssistant,
            .customAgent,
            .customContext,
        ])
        #expect(rules.last?.configuration?.aiTrigger?.name == "Context Pack")
    }

    @Test func importsNamedAndLauncherTriggers() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: namedTriggersJSON()).rules

        #expect(rules.map(\.gesture) == [
            .reusableNamedTrigger,
            .launcherSimpleJSONItem,
        ])
        #expect(rules.map { $0.configuration?.namedTrigger?.kind } == [
            .reusableNamedTrigger,
            .launcherSimpleJSONItem,
        ])
        #expect(rules.map { $0.configuration?.namedTrigger?.name } == [
            "quick_note",
            "Quick Links",
        ])
    }

    @Test func importsMenuBarIconTriggers() throws {
        let rules = try BTTGestureImporter.importProfile(fromJSON: menuBarIconTriggersJSON()).rules

        #expect(rules.map(\.gesture) == [
            .menuBarIcon,
            .menuBarIconAppleScript,
            .menuBarIconShellScript,
            .menuBarIconAlwaysHidden,
        ])
        #expect(rules.map { $0.configuration?.menuBarIconTrigger?.kind } == [
            .standard,
            .appleScript,
            .shellScript,
            .alwaysHidden,
        ])
        #expect(rules.first?.configuration?.menuBarIconTrigger?.sfSymbolName == "star.fill")
        #expect(rules[1].configuration?.menuBarIconTrigger?.name == "Status")
    }

    @Test func importsAccelerometerConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: sensorJSON(type: 842)).rules.first

        #expect(rule?.gesture == .accelerometerZAbove)
        #expect(rule?.configuration?.sensorTrigger == SensorTrigger(metric: "accelerometer.z",
                                                                   condition: .above(-0.9,
                                                                                     retriggerDelta: 0.1,
                                                                                     triggerOnInitial: false)))
    }

    @Test func importsGenericDeviceConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: genericDeviceJSON()).rules.first

        #expect(rule?.gesture == .genericDeviceTrigger)
        #expect(rule?.configuration?.genericDeviceTrigger == GenericDeviceTrigger(
            deviceName: "Surface Dial*",
            command: "rotateRight",
            requiredValues: ["control": "dial", "pressed": "true", "value": "1"],
            analyzerScript: "raw.byte0 === '1' ? 'rotateRight' : null"
        ))
    }

    @Test func importsMIDITriggerConfiguration() throws {
        let rule = try BTTGestureImporter.importProfile(fromJSON: midiJSON()).rules.first

        #expect(rule?.gesture == .midiTrigger)
        #expect(rule?.configuration?.midiTrigger == MIDITrigger(command: 159,
                                                               number: 64,
                                                               deviceName: "KeyLab*",
                                                                channel: 2,
                                                                valueCondition: .greaterThan(63),
                                                                requiredActiveNumbers: [60, 67],
                                                                repeatDelay: 0.25,
                                                                repeatRate: 0.10))
    }

    @Test func importsSiriRemoteJSONGestures() throws {
        let pairs: [(Int, GestureKind)] = [
            (320, .siriRemoteVolumeUp),
            (321, .siriRemoteVolumeDown),
            (322, .siriRemoteSiri),
            (323, .siriRemotePlayPause),
            (324, .siriRemoteTVScreen),
            (325, .siriRemoteMenu),
            (332, .siriRemoteVolumeUpHold),
            (333, .siriRemoteVolumeDownHold),
            (334, .siriRemoteSiriHold),
            (335, .siriRemotePlayPauseHold),
            (336, .siriRemoteTVScreenHold),
            (337, .siriRemoteMenuHold),
            (326, .siriRemoteTouchpadClick),
            (338, .siriRemoteTouchpadClickHold),
            (327, .siriRemoteTouchpadSwipeLeft),
            (328, .siriRemoteTouchpadSwipeRight),
            (329, .siriRemoteTouchpadSwipeUp),
            (330, .siriRemoteTouchpadSwipeDown),
            (331, .siriRemoteTouchpadTap),
            (339, .siriRemoteTouchpadClickLeft),
            (340, .siriRemoteTouchpadClickRight),
            (341, .siriRemoteTouchpadClickTop),
            (342, .siriRemoteTouchpadClickBottom),
            (343, .siriRemoteTouchpadTapLeft),
            (344, .siriRemoteTouchpadTapRight),
            (345, .siriRemoteTouchpadTapTop),
            (346, .siriRemoteTouchpadTapBottom),
            (347, .siriRemoteTouchpadClickHoldLeft),
            (348, .siriRemoteTouchpadClickHoldRight),
            (349, .siriRemoteTouchpadClickHoldTop),
            (350, .siriRemoteTouchpadClickHoldBottom),
            (351, .siriRemoteButtonLeft),
            (352, .siriRemoteButtonRight),
            (353, .siriRemoteButtonUp),
            (354, .siriRemoteButtonDown),
            (355, .siriRemotePower),
            (356, .siriRemoteButtonLeftHold),
            (357, .siriRemoteButtonRightHold),
            (358, .siriRemoteButtonUpHold),
            (359, .siriRemoteButtonDownHold),
            (360, .siriRemotePowerHold),
            (361, .siriRemoteMute),
            (362, .siriRemoteMuteHold),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(fromJSON: siriRemoteJSON(type: type)).rules.first

            #expect(rule?.gesture == kind)
            #expect(rule?.action == .keyboardShortcut([.command, .keyT]))
        }
    }

    @Test func importsSiriRemoteLegacyTriggerClassAlias() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: siriRemoteJSON(type: 320, triggerClass: "BTTTriggerTypeBTTRemote")
        ).rules.first

        #expect(rule?.gesture == .siriRemoteVolumeUp)
    }

    @Test func importsSiriRemoteTouchReleaseActionCategoryAsReleaseGesture() throws {
        let pairs: [(Int, GestureKind)] = [
            (320, .siriRemoteVolumeUpRelease),
            (321, .siriRemoteVolumeDownRelease),
            (322, .siriRemoteSiriRelease),
            (323, .siriRemotePlayPauseRelease),
            (324, .siriRemoteTVScreenRelease),
            (325, .siriRemoteMenuRelease),
            (326, .siriRemoteTouchpadClickRelease),
            (327, .siriRemoteTouchpadSwipeLeftRelease),
            (328, .siriRemoteTouchpadSwipeRightRelease),
            (329, .siriRemoteTouchpadSwipeUpRelease),
            (330, .siriRemoteTouchpadSwipeDownRelease),
            (331, .siriRemoteTouchpadTapRelease),
            (339, .siriRemoteTouchpadClickLeftRelease),
            (340, .siriRemoteTouchpadClickRightRelease),
            (341, .siriRemoteTouchpadClickTopRelease),
            (342, .siriRemoteTouchpadClickBottomRelease),
            (343, .siriRemoteTouchpadTapLeftRelease),
            (344, .siriRemoteTouchpadTapRightRelease),
            (345, .siriRemoteTouchpadTapTopRelease),
            (346, .siriRemoteTouchpadTapBottomRelease),
            (351, .siriRemoteButtonLeftRelease),
            (352, .siriRemoteButtonRightRelease),
            (353, .siriRemoteButtonUpRelease),
            (354, .siriRemoteButtonDownRelease),
            (355, .siriRemotePowerRelease),
            (361, .siriRemoteMuteRelease),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: siriRemoteJSON(type: type, actionCategory: 3)
            ).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsSiriRemoteDedicatedTouchReleaseActionCategory() throws {
        let rule = try BTTGestureImporter.importProfile(
            fromJSON: dedicatedCategoryJSON(triggerClass: "BTTTriggerTypeSiriRemote",
                                            triggerType: 327,
                                            description: nil,
                                            categoryKey: "BTTActionCategoryTouchRelease")
        ).rules.first

        #expect(rule?.gesture == .siriRemoteTouchpadSwipeLeftRelease)
    }

    @Test func importsSiriRemoteLongPressActionCategoryAsHoldGesture() throws {
        let pairs: [(Int, GestureKind)] = [
            (320, .siriRemoteVolumeUpHold),
            (321, .siriRemoteVolumeDownHold),
            (322, .siriRemoteSiriHold),
            (323, .siriRemotePlayPauseHold),
            (324, .siriRemoteTVScreenHold),
            (325, .siriRemoteMenuHold),
            (326, .siriRemoteTouchpadClickHold),
            (339, .siriRemoteTouchpadClickHoldLeft),
            (340, .siriRemoteTouchpadClickHoldRight),
            (341, .siriRemoteTouchpadClickHoldTop),
            (342, .siriRemoteTouchpadClickHoldBottom),
            (351, .siriRemoteButtonLeftHold),
            (352, .siriRemoteButtonRightHold),
            (353, .siriRemoteButtonUpHold),
            (354, .siriRemoteButtonDownHold),
            (355, .siriRemotePowerHold),
            (361, .siriRemoteMuteHold),
        ]

        for (type, kind) in pairs {
            let rule = try BTTGestureImporter.importProfile(
                fromJSON: siriRemoteJSON(type: type, actionCategory: 2)
            ).rules.first

            #expect(rule?.gesture == kind)
        }
    }

    @Test func importsCurrentBTTSchema() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let profile = BTTGestureImporter.importProfile(from: url)

        let hasTipTapRight = profile.rules.contains {
            $0.appBundleID == "com.google.Chrome" &&
            $0.gesture == .tipTapRight &&
            $0.action == GestureAction.keyboardShortcut([.control, .tab])
        }
        let hasTipTapLeft = profile.rules.contains {
            $0.appBundleID == "com.google.Chrome" &&
            $0.gesture == .tipTapLeft &&
            $0.action == GestureAction.keyboardShortcut([.control, .shift, .tab])
        }
        let hasTwoFingerTipTapNewTab = profile.rules.contains {
            $0.action == GestureAction.keyboardShortcut([.command, .keyT])
        }

        #expect(hasTipTapRight)
        #expect(hasTipTapLeft)
        #expect(hasTwoFingerTipTapNewTab)
    }

    @Test func importsNewerBTTSchema() throws {
        let url = try makeBTTFixture(gestureEntity: 9, relationGestureColumn: "Z_9APPS_GESTURES")
        let profile = BTTGestureImporter.importProfile(from: url)

        let hasTipTapRight = profile.rules.contains {
            $0.gesture == GestureKind.tipTapRight &&
            $0.action == GestureAction.keyboardShortcut([.control, .tab])
        }
        let hasTipTapLeft = profile.rules.contains {
            $0.gesture == GestureKind.tipTapLeft &&
            $0.action == GestureAction.keyboardShortcut([.control, .shift, .tab])
        }

        #expect(profile.rules.count == 3)
        #expect(hasTipTapRight)
        #expect(hasTipTapLeft)
    }

    @Test func reportsSkippedEnabledSQLiteRows() throws {
        let url = try makeBTTFixture(gestureEntity: 9, relationGestureColumn: "Z_9APPS_GESTURES")
        let result = BTTGestureImporter.databaseImport(from: url)

        #expect(result.profile.rules.count == 3)
        #expect(result.skipped == 1)
    }
}

func makeBTTFixture(gestureEntity: Int, relationGestureColumn: String) throws -> URL {
    let url = FileManager.default.temporaryDirectory
        .appendingPathComponent("MetalBTT-\(UUID().uuidString).sqlite")
    var db: OpaquePointer?
    guard sqlite3_open(url.path, &db) == SQLITE_OK, let db else {
        throw FixtureError.openFailed
    }
    defer { sqlite3_close(db) }

    try exec(db, "create table Z_PRIMARYKEY (Z_ENT integer, Z_NAME varchar);")
    try exec(db, """
    create table ZBTTBASEENTITY (
        Z_PK integer primary key,
        Z_ENT integer,
        ZNAME varchar,
        ZBUNDLEIDENTIFIER varchar,
        ZGESTURETYPE integer,
        ZISTOUCHPAD integer,
        ZISENABLED integer,
        ZACTION integer,
        ZSHORTCUT varchar,
        ZBELONGSTOPRESET2 integer,
        ZACTIVATED integer
    );
    """)
    try exec(db, "create table Z_2APPS_GESTURES (Z_2GESTURES integer, \(relationGestureColumn) integer);")
    try exec(db, "insert into Z_PRIMARYKEY (Z_ENT, Z_NAME) values (\(gestureEntity), 'Gesture');")
    try exec(db, "insert into ZBTTBASEENTITY (Z_PK, Z_ENT, ZACTIVATED) values (43, 11, 2);")
    try exec(db, "insert into ZBTTBASEENTITY (Z_PK, Z_ENT, ZNAME, ZBUNDLEIDENTIFIER) values (4, 2, 'Google Chrome', 'com.google.Chrome');")
    try insertGesture(db, pk: 17, entity: gestureEntity, type: 114, shortcut: "59,48")
    try insertGesture(db, pk: 22, entity: gestureEntity, type: 113, shortcut: "59,56,48")
    try insertGesture(db, pk: 36, entity: gestureEntity, type: 133, shortcut: "55,17")
    try exec(
        db,
        """
        insert into ZBTTBASEENTITY
            (Z_PK, Z_ENT, ZGESTURETYPE, ZISTOUCHPAD, ZISENABLED, ZACTION, ZSHORTCUT, ZBELONGSTOPRESET2)
            values (40, \(gestureEntity), 999, 1, 1, -1, '55,17', 43),
                   (41, \(gestureEntity), 114, 1, 0, -1, '55,17', 43);
        insert into Z_2APPS_GESTURES (Z_2GESTURES, \(relationGestureColumn))
            values (4, 17), (4, 22), (4, 36), (4, 40), (4, 41);
        """)
    return url
}

private func magicMouseJSON(type: Int,
                            description: String,
                            extra: String = "",
                            actionCategory: Int? = nil) -> Data {
    let categoryLine = actionCategory.map { "\"BTTActionCategory\": \($0)," } ?? ""
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeMagicMouse",
          "BTTTriggerType": \(type),
          "BTTTriggerTypeDescription": "\(description)",
          \(extra)
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            \(categoryLine)
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func trackpadJSON(type: Int,
    description: String,
    triggerClass: String = "BTTTriggerTypeTouchpadAll",
    additionalConfiguration: String? = nil,
    actionCategory: Int? = nil,
    shortcut: String? = "55,17",
    actionType: Int = 264,
    actionExtra: String = "",
    requiredModifierKeys: Int? = nil
) -> Data {
    let additionalLine = additionalConfiguration.map { "\"BTTAdditionalConfiguration\": \"\($0)\"," } ?? ""
    let categoryLine = actionCategory.map { "\"BTTActionCategory\": \($0)," } ?? ""
    let modifierLine = requiredModifierKeys.map { "\"BTTRequiredModifierKeys\": \($0)," } ?? ""
    let shortcutLine = shortcut.map { "\"BTTShortcutToSend\": \"\($0)\"" } ?? ""
    return Data(
        """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Global",
            "BTTAppBundleIdentifier": "BT.G",
            "BTTTriggers": [{
              "BTTTriggerClass": "\(triggerClass)",
              "BTTTriggerType": \(type),
              "BTTTriggerTypeDescription": "\(description)",
              \(additionalLine)
              \(modifierLine)
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": \(actionType),
                \(categoryLine)
                \(actionExtra)
                \(shortcutLine)
              }]
            }]
          }]
        }
        """.utf8)
}

private func normalMouseJSON(type: Int,
                             triggerClass: String = "BTTTriggerTypeMouse",
                             descriptionReadOnly: String? = nil,
                             actionCategory: Int? = nil) -> Data {
    let descriptionLine = descriptionReadOnly.map { "\"BTTTriggerTypeDescriptionReadOnly\": \"\($0)\"," } ?? ""
    let categoryLine = actionCategory.map { "\"BTTActionCategory\": \($0)," } ?? ""
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "\(triggerClass)",
          "BTTTriggerType": \(type),
          \(descriptionLine)
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            \(categoryLine)
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func scrollModifierJSON(type: Int, description: String, requiredKeys: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeNormalMouse",
          "BTTTriggerType": \(type),
          "BTTTriggerTypeDescriptionReadOnly": "\(description)",
          "BTTEnabled": 1,
          "BTTAdditionalDataJSON": {
            "BTTScrollModifierRequiredKeys": \(requiredKeys)
          }
        }]
      }]
    }
    """.utf8)
}

private func gestureDescriptionJSON(triggerClass: String,
                                    type: Int,
                                    description: String,
                                    descriptionReadOnly: String) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "\(triggerClass)",
          "BTTTriggerType": \(type),
          "BTTTriggerTypeDescription": "\(description)",
          "BTTTriggerTypeDescriptionReadOnly": "\(descriptionReadOnly)",
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func dedicatedCategoryJSON(triggerClass: String,
                                   triggerType: Int,
                                   description: String?,
                                   categoryKey: String) -> Data {
    let descriptionLine = description.map { "\"BTTTriggerTypeDescription\": \"\($0)\"," } ?? ""
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "\(triggerClass)",
          "BTTTriggerType": \(triggerType),
          \(descriptionLine)
          "BTTEnabled": 1,
          "\(categoryKey)": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func touchBarJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeTouchBar",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func streamDeckJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeStreamDeck",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func streamDeckConfiguredJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeStreamDeck",
            "BTTTriggerType": 719,
            "BTTUUID": "deck-1",
            "BTTStreamDeckButtonName": "Build",
            "BTTTriggerConfig": {
              "BTTStreamDeckSN": "SN-1",
              "BTTStreamDeckUseFixedRowCol": true,
              "BTTStreamDeckFixedRow": 2,
              "BTTStreamDeckFixedCol": 3
            },
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,11"}],
            "BTTActionCategoryLongPress": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,45"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeStreamDeck",
            "BTTTriggerType": 745,
            "BTTUUID": "dial-1",
            "BTTStreamDeckButtonName": "Dial",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,15"}]
          }
        ]
      }]
    }
    """.utf8)
}

private func inputDeviceJSON(triggerClass: String, type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "\(triggerClass)",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func sensorJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTRepeatDelay": -0.9,
          "BTTRepeatRate": 0.25,
          "BTTNumber1": 0.1,
          "BTTTriggerOnDown": 0,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func batteryJSON(type: Int) -> Data {
    let threshold = type == 707 ? "80" : "20"
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "\(threshold)",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func wifiJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTWifiName": "Studio",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func applicationEventJSON(type: Int) -> Data {
    let additionalConfiguration = (670...673).contains(type)
        ? #"          "BTTAdditionalConfiguration": "file:///Applications/Safari.app","# + "\n"
        : ""
    return Data(("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
"""
    + additionalConfiguration
    + """
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """).utf8)
}

private func systemEventJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func displayJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "Studio.*",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func usbDeviceJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTUSBDeviceName": "YubiKey.*",
          "BTTUSBDeviceSerial": "abc123",
          "BTTUSBDeviceVendorID": 4176,
          "BTTUSBDeviceProductID": 1031,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func bluetoothDeviceJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTUSBDeviceName": "Magic.*",
          "BTTUSBDeviceSerial": "aa-bb-cc",
          "BTTUSBDeviceVendorID": 76,
          "BTTUSBDeviceProductID": 613,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func bleProximityJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "beacon-uuid",
          "BTTTriggerConfig": {
            "BTTBTLEUUID": "beacon-uuid",
            "BTTBTLEName": "Desk Beacon",
            "BTTBTLELeaveRSSI": "3.0"
          },
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func distributedNotificationJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 607,
          "BTTEnabled": 1,
          "BTTDistributedNotificationName": "com.example.changed",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func fileChangeJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 807,
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "/Users/me/Documents;;/Users/me/Desktop",
          "BTTFileChangeType": 8,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func inputSourceJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 687,
          "BTTEnabled": 1,
          "BTTInputSourceName": "ABC",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func didOpenURLJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 682,
          "BTTEnabled": 1,
          "BTTDidOpenURLAdress": "https://*.example.com/*",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func dataTriggerJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func variableTriggerJSON(type: Int, name: String) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "\(name)",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func audioDeviceJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func powerModeJSON(mode: String?) -> Data {
    let modeLine = mode.map { "\"BTTGestureConfig\": \"\($0)\"," } ?? ""
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 848,
          "BTTEnabled": 1,
          \(modeLine)
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func notificationTriggerJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func scriptOutputChangedJSON() -> Data {
    let data = #"{"BTTMonitoredJS":"Application('System Events').processes.length"}"#
        .data(using: .utf8)!
        .base64EncodedString()
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 796,
          "BTTEnabled": 1,
          "BTTAdditionalData": "\(data)",
          "BTTATCCheckInterval": 3,
          "BTTATCTriggerForInitialValue": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func advancedConditionChangedJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 797,
          "BTTEnabled": 1,
          "BTTTriggerConditionsData": "base64-predicate",
          "BTTTriggerConditionsFormatReadOnly": "Frontmost app is Safari",
          "BTTATCCheckInterval": 5,
          "BTTATCTriggerForInitialValue": 0,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func dateTimeJSON(configuration: String) -> Data {
    let escaped = configuration
        .replacingOccurrences(of: "\\", with: "\\\\")
        .replacingOccurrences(of: "\"", with: "\\\"")
        .replacingOccurrences(of: "\n", with: "")
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 678,
          "BTTEnabled": 1,
          "BTTAdditionalConfiguration": "\(escaped)",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func machineTriggerJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 641,
          "BTTEnabled": 1,
          "BTTMachineSerialNumber": "C02TEST12345",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func conditionalActivationJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTGestureConfig": "Work",
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,5"
          }]
        }]
      }]
    }
    """.utf8)
}

private func bttMobileJSON(type: Int) -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,11"
          }]
        }]
      }]
    }
    """.utf8)
}

private func dockIconJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 675,
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,2"
          }]
        }]
      }]
    }
    """.utf8)
}

private func finderContextMenuJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTUUID": "MENU-UUID-1",
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 791,
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,3"
          }]
        }]
      }]
    }
    """.utf8)
}

private func inputTextJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 819,
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,34"
          }]
        }]
      }]
    }
    """.utf8)
}

private func logitechCraftCrownJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 826,
          "BTTEnabled": 1,
          "BTTActionsToExecute": [
            {
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            },
            {
              "BTTPredefinedActionType": 264,
              "BTTActionCategory": 40,
              "BTTShortcutToSend": "55,123"
            },
            {
              "BTTPredefinedActionType": 264,
              "BTTActionCategory": 43,
              "BTTShortcutToSend": "55,124"
            },
            {
              "BTTPredefinedActionType": 264,
              "BTTActionCategory": 45,
              "BTTShortcutToSend": "55,1"
            },
            {
              "BTTPredefinedActionType": 264,
              "BTTActionCategory": 46,
              "BTTShortcutToSend": "55,2"
            }
          ]
        }]
      }]
    }
    """.utf8)
}

private func logitechCraftCrownNamedCategoryJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 826,
          "BTTEnabled": 1,
          "BTTActionCategoryLogitechCrownRotateRightCont": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,124"
          }],
          "BTTActionCategoryLogitechCrownRelease": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,2"
          }]
        }]
      }]
    }
    """.utf8)
}

private func triggerPluginJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 837,
          "BTTGestureConfig": "com.example.watch",
          "BTTAdditionalData": {
            "plugin_var_watchPath": "~/Desktop"
          },
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,35"
          }]
        }]
      }]
    }
    """.utf8)
}

private func aiTriggersJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 827,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,0"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 828,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,1"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 831,
            "BTTGestureConfig": "Skill",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,2"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 832,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,3"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 812,
            "BTTGestureConfig": "Writer",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,4"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 814,
            "BTTGestureConfig": "Context Pack",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,5"}]
          }
        ]
      }]
    }
    """.utf8)
}

private func namedTriggersJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 643,
            "BTTTriggerName": "quick_note",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,45"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 849,
            "BTTGestureConfig": "Quick Links",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,37"}]
          }
        ]
      }]
    }
    """.utf8)
}

private func menuBarIconTriggersJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 674,
            "BTTTriggerName": "Static",
            "BTTTriggerConfig": {"BTTTouchBarItemSFSymbolDefaultIcon": "star.fill"},
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,1"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 680,
            "BTTTriggerName": "Status",
            "BTTTriggerConfig": {"BTTTouchBarAppleScriptString": "return \\"OK\\""},
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,2"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 681,
            "BTTTriggerName": "Build",
            "BTTTriggerConfig": {"BTTTouchBarShellScriptString": "echo ok"},
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,3"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 803,
            "BTTTriggerName": "Hidden",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,4"}]
          }
        ]
      }]
    }
    """.utf8)
}

private func surfaceItemTriggersJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeNotchBar",
            "BTTTriggerType": 696,
            "BTTUUID": "notch-1",
            "BTTTouchBarButtonName": "Weather",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,31"}]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeFloatingMenu",
            "BTTTriggerType": 773,
            "BTTUUID": "menu-1",
            "BTTTriggerName": "Open",
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,34"}]
          }
        ]
      }]
    }
    """.utf8)
}

private func touchBarItemTriggerJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeTouchBar",
          "BTTTriggerType": 629,
          "BTTUUID": "touch-1",
          "BTTTouchBarButtonName": "Build",
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{"BTTPredefinedActionType": 264, "BTTShortcutToSend": "55,11"}]
        }]
      }]
    }
    """.utf8)
}

private func keyboardShortcutJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeKeyboardShortcut",
          "BTTTriggerType": 0,
          "BTTEnabled": 1,
          "BTTTriggerOnDown": 0,
          "BTTShortcutKeyCode": 49,
          "BTTShortcutModifierKeys": 1048576,
          "BTTKeyboardShortcutMinTime": 0.2,
          "BTTKeyboardShortcutMaxTime": 1.0,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func keySequenceJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeKeySequence",
          "BTTTriggerType": 624,
          "BTTEnabled": 1,
          "BTTKeySequence": "56,56,56",
          "BTTCharactersToDeleteAfterwards": 0,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func keyRemapJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
          "BTTTriggerType": 805,
          "BTTEnabled": 1,
          "BTTKeyRemapFromKey": "right_shift",
          "BTTKeyRemapToKey": "forward_delete",
          "BTTKeyRemapKeyboard": "Built-In Keyboard"
        }]
      }]
    }
    """.utf8)
}

private func screenPointerJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 609,
            "BTTEnabled": 1,
            "BTTRepeatDelay": 0.25,
            "BTTAllowDragging": 1,
            "BTTActionsToExecute": [{
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            }]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 664,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            }]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 770,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            }]
          },
          {
            "BTTTriggerClass": "BTTTriggerTypeOtherTriggers",
            "BTTTriggerType": 662,
            "BTTEnabled": 1,
            "BTTActionsToExecute": [{
              "BTTPredefinedActionType": 264,
              "BTTShortcutToSend": "55,17"
            }]
          }
        ]
      }]
    }
    """.utf8)
}

private func genericDeviceJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeGenericDevice",
          "BTTTriggerType": 764,
          "BTTEnabled": 1,
          "BTTGenericDeviceName": "Surface Dial*",
          "BTTGenericDeviceConfiguration": {
            "command": "rotateRight",
            "control": "dial",
            "pressed": true,
            "value": 1,
            "analyzerScript": "raw.byte0 === '1' ? 'rotateRight' : null"
          },
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func midiJSON() -> Data {
    Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "BTTTriggerTypeMIDI",
          "BTTTriggerType": 650,
          "BTTEnabled": 1,
          "BTTRepeatDelay": 0.25,
          "BTTRepeatRate": 0.10,
          "BTTTriggerConfig": {
            "BTTMidiCommand": 159,
            "BTTMidiNoteOrControlNumber": 64,
            "BTTMidiTriggerDeviceName": "KeyLab*",
            "BTTMidiChannel": 2,
            "BTTMidiValueCondition": "greaterThan",
            "BTTMidiValue": 63,
            "BTTMidiActiveNotes": "60,67"
          },
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func siriRemoteJSON(type: Int,
                            triggerClass: String = "BTTTriggerTypeSiriRemote",
                            actionCategory: Int? = nil) -> Data {
    let categoryLine = actionCategory.map { "\"BTTActionCategory\": \($0)," } ?? ""
    return Data("""
    {
      "BTTPresetContent": [{
        "BTTAppName": "Global",
        "BTTAppBundleIdentifier": "BT.G",
        "BTTTriggers": [{
          "BTTTriggerClass": "\(triggerClass)",
          "BTTTriggerType": \(type),
          "BTTEnabled": 1,
          "BTTActionsToExecute": [{
            "BTTPredefinedActionType": 264,
            \(categoryLine)
            "BTTShortcutToSend": "55,17"
          }]
        }]
      }]
    }
    """.utf8)
}

private func insertGesture(_ db: OpaquePointer, pk: Int, entity: Int, type: Int, shortcut: String) throws {
    try exec(db, """
    insert into ZBTTBASEENTITY
        (Z_PK, Z_ENT, ZGESTURETYPE, ZISTOUCHPAD, ZISENABLED, ZACTION, ZSHORTCUT, ZBELONGSTOPRESET2)
    values
        (\(pk), \(entity), \(type), 1, 1, -1, '\(shortcut)', 43);
    """)
}

private func exec(_ db: OpaquePointer, _ sql: String) throws {
    var error: UnsafeMutablePointer<CChar>?
    if sqlite3_exec(db, sql, nil, nil, &error) != SQLITE_OK {
        defer { sqlite3_free(error) }
        throw FixtureError.execFailed(error.map { String(cString: $0) } ?? "unknown sqlite error")
    }
}

private enum FixtureError: Error {
    case openFailed
    case execFailed(String)
}
