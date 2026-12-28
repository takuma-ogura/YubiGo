import Foundation
import CoreGraphics

public enum ModifierKey: String, Codable, Hashable, CaseIterable, Sendable {
    case command, option, control, shift, function

    public static func bttKeys(from flags: Int) -> Set<ModifierKey> {
        Set(allCases.filter { flags & $0.bttFlag != 0 })
    }

    var bttFlag: Int {
        switch self {
        case .command: 1_048_576
        case .option: 524_288
        case .control: 262_144
        case .shift: 131_072
        case .function: 8_388_608
        }
    }
}

public enum ShortcutKey: String, Codable, Hashable, CaseIterable, Sendable {
    case command, shift, option, control, rightCommand, rightShift, rightOption, rightControl, function, `return`
    case keyA, keyS, keyD, keyF, keyH, keyG, keyZ, keyX, keyC, keyV
    case keyB, keyQ, keyW, keyE, keyR, keyY, keyT, keyO, keyU, keyI, keyP
    case keyL, keyJ, keyK, keyN, keyM
    case digit0, digit1, digit2, digit3, digit4, digit5, digit6, digit7, digit8, digit9
    case semicolon, comma, equals, period, slash, quote, minus, leftBracket, backslash, rightBracket, grave
    case numpad0, numpad1, numpad2, numpad3, numpad4, numpad5, numpad6, numpad7, numpad8, numpad9
    case numpadMultiply, numpadPlus, numpadMinus, numpadDecimal, numpadDivide, numpadEquals, numpadClear
    case tab, space, delete, forwardDelete, escape
    case pageUp, pageDown, home, end, numpadEnter, numpadComma
    case eisu, kana, yen, underscore
    case f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15, f16, f17, f18, f19, f20
    case leftArrow, rightArrow, upArrow, downArrow

    public var keyCode: CGKeyCode {
        switch self {
        case .keyA: 0
        case .keyS: 1
        case .keyD: 2
        case .keyF: 3
        case .keyH: 4
        case .keyG: 5
        case .keyZ: 6
        case .keyX: 7
        case .keyC: 8
        case .keyV: 9
        case .keyB: 11
        case .keyQ: 12
        case .keyW: 13
        case .keyE: 14
        case .keyR: 15
        case .keyY: 16
        case .keyT: 17
        case .digit1: 18
        case .digit2: 19
        case .digit3: 20
        case .digit4: 21
        case .digit6: 22
        case .digit5: 23
        case .equals: 24
        case .digit9: 25
        case .digit7: 26
        case .minus: 27
        case .digit8: 28
        case .digit0: 29
        case .rightBracket: 30
        case .keyO: 31
        case .keyU: 32
        case .leftBracket: 33
        case .keyI: 34
        case .keyP: 35
        case .keyL: 37
        case .keyJ: 38
        case .quote: 39
        case .keyK: 40
        case .semicolon: 41
        case .backslash: 42
        case .comma: 43
        case .slash: 44
        case .keyN: 45
        case .keyM: 46
        case .period: 47
        case .return: 36
        case .tab: 48
        case .space: 49
        case .grave: 50
        case .delete: 51
        case .escape: 53
        case .numpadEnter: 76
        case .numpadComma: 95
        case .yen: 93
        case .underscore: 94
        case .eisu: 102
        case .kana: 104
        case .rightCommand: 54
        case .home: 115
        case .pageUp: 116
        case .forwardDelete: 117
        case .end: 119
        case .pageDown: 121
        case .command: 55
        case .shift: 56
        case .option: 58
        case .control: 59
        case .rightShift: 60
        case .rightOption: 61
        case .rightControl: 62
        case .function: 63
        case .numpadDecimal: 65
        case .numpadMultiply: 67
        case .numpadPlus: 69
        case .numpadClear: 71
        case .numpadDivide: 75
        case .numpadMinus: 78
        case .numpadEquals: 81
        case .numpad0: 82
        case .numpad1: 83
        case .numpad2: 84
        case .numpad3: 85
        case .numpad4: 86
        case .numpad5: 87
        case .numpad6: 88
        case .numpad7: 89
        case .numpad8: 91
        case .numpad9: 92
        case .f1: 122
        case .f2: 120
        case .f3: 99
        case .f4: 118
        case .f5: 96
        case .f6: 97
        case .f7: 98
        case .f8: 100
        case .f9: 101
        case .f10: 109
        case .f11: 103
        case .f12: 111
        case .f13: 105
        case .f14: 107
        case .f15: 113
        case .f16: 106
        case .f17: 64
        case .f18: 79
        case .f19: 80
        case .f20: 90
        case .leftArrow: 123
        case .rightArrow: 124
        case .downArrow: 125
        case .upArrow: 126
        }
    }

    public init?(keyCode: CGKeyCode) {
        guard let key = Self.allCases.first(where: { $0.keyCode == keyCode }) else { return nil }
        self = key
    }

    public var modifierEventFlag: CGEventFlags? {
        switch self {
        case .command, .rightCommand: .maskCommand
        case .shift, .rightShift: .maskShift
        case .option, .rightOption: .maskAlternate
        case .control, .rightControl: .maskControl
        case .function: .maskSecondaryFn
        default: nil
        }
    }

    public var displayName: String {
        switch self {
        case .command: "⌘"
        case .shift: "⇧"
        case .option: "⌥"
        case .control: "⌃"
        case .rightCommand: "Right ⌘"
        case .rightShift: "Right ⇧"
        case .rightOption: "Right ⌥"
        case .rightControl: "Right ⌃"
        case .function: "fn"
        case .return: "Return"
        case .tab: "Tab"
        case .space: "Space"
        case .delete: "Delete"
        case .forwardDelete: "Forward Delete"
        case .escape: "Escape"
        case .numpadEnter: "Numpad Enter"
        case .numpadComma: "Numpad Comma"
        case .yen: "¥"
        case .underscore: "_"
        case .eisu: "英数"
        case .kana: "かな"
        case .pageUp: "Page Up"
        case .pageDown: "Page Down"
        case .home: "Home"
        case .end: "End"
        case .leftArrow: "←"
        case .rightArrow: "→"
        case .upArrow: "↑"
        case .downArrow: "↓"
        case .f1: "F1"
        case .f2: "F2"
        case .f3: "F3"
        case .f4: "F4"
        case .f5: "F5"
        case .f6: "F6"
        case .f7: "F7"
        case .f8: "F8"
        case .f9: "F9"
        case .f10: "F10"
        case .f11: "F11"
        case .f12: "F12"
        case .f13: "F13"
        case .f14: "F14"
        case .f15: "F15"
        case .f16: "F16"
        case .f17: "F17"
        case .f18: "F18"
        case .f19: "F19"
        case .f20: "F20"
        case .keyA: "A"
        case .keyS: "S"
        case .keyD: "D"
        case .keyF: "F"
        case .keyH: "H"
        case .keyG: "G"
        case .keyZ: "Z"
        case .keyX: "X"
        case .keyC: "C"
        case .keyV: "V"
        case .keyB: "B"
        case .keyQ: "Q"
        case .keyW: "W"
        case .keyE: "E"
        case .keyR: "R"
        case .keyY: "Y"
        case .keyT: "T"
        case .keyO: "O"
        case .keyU: "U"
        case .keyI: "I"
        case .keyP: "P"
        case .keyL: "L"
        case .keyJ: "J"
        case .keyK: "K"
        case .keyN: "N"
        case .keyM: "M"
        case .digit0: "0"
        case .digit1: "1"
        case .digit2: "2"
        case .digit3: "3"
        case .digit4: "4"
        case .digit5: "5"
        case .digit6: "6"
        case .digit7: "7"
        case .digit8: "8"
        case .digit9: "9"
        case .semicolon: ";"
        case .comma: ","
        case .equals: "="
        case .period: "."
        case .slash: "/"
        case .quote: "'"
        case .minus: "-"
        case .leftBracket: "["
        case .backslash: "\\"
        case .rightBracket: "]"
        case .grave: "`"
        case .numpad0: "Numpad 0"
        case .numpad1: "Numpad 1"
        case .numpad2: "Numpad 2"
        case .numpad3: "Numpad 3"
        case .numpad4: "Numpad 4"
        case .numpad5: "Numpad 5"
        case .numpad6: "Numpad 6"
        case .numpad7: "Numpad 7"
        case .numpad8: "Numpad 8"
        case .numpad9: "Numpad 9"
        case .numpadMultiply: "Numpad *"
        case .numpadPlus: "Numpad +"
        case .numpadMinus: "Numpad -"
        case .numpadDecimal: "Numpad ."
        case .numpadDivide: "Numpad /"
        case .numpadEquals: "Numpad ="
        case .numpadClear: "Numpad Clear"
        }
    }
}

public enum GestureKind: String, Codable, Hashable, CaseIterable, Sendable {
    case tipTapRight
    case tipTapLeft
    case tipTapRightTwoFinger
    case tipTapLeftTwoFinger
    case tipTapMiddle
    case tipTapLeftThreeFinger
    case tipTapRightThreeFinger
    case tipTapLeftFourFinger
    case tipTapRightFourFinger
    case tipSwipeLeftFingerDown
    case tipSwipeLeftFingerUp
    case tipSwipeLeftFingerRight
    case tipSwipeLeftFingerLeft
    case releaseLastFinger
    case releaseLastFingerAfterOneFinger
    case releaseLastFingerAfterTwoFingers
    case releaseLastFingerAfterThreeFingers
    case releaseLastFingerAfterFourFingers
    case releaseLastFingerAfterFiveFingers
    case magicMouseOneFingerTouchTop
    case magicMouseTwoFingerTouchTop
    case magicMouseThreeFingerTouchTop
    case oneFingerTouchStart
    case oneFingerLongTouch
    case oneFingerTap
    case oneFingerDoubleTap
    case magicMouseOneFingerTapLeft
    case magicMouseOneFingerTapRight
    case magicMouseOneFingerMiddleClick
    case magicMouseOneFingerTapMiddle
    case magicMouseOneFingerTapAboveApple
    case magicMouseScrollUp
    case magicMouseScrollDown
    case trackpadScrollUp
    case trackpadScrollDown
    case normalMouseScrollDown
    case normalMouseScrollUp
    case normalMouseScrollLeft
    case normalMouseScrollRight
    case normalMouseFirstScrollDown
    case normalMouseFirstScrollUp
    case normalMouseFirstScrollLeft
    case normalMouseFirstScrollRight
    case normalMouseClick
    case normalMouseDoubleClick
    case normalMouseTripleClick
    case normalMouseQuadrupleClick
    case normalMouseButtonCombo
    case normalMouseDragDown
    case normalMouseDragUp
    case normalMouseDragLeft
    case normalMouseDragRight
    case normalMouseDragDownContinuous
    case normalMouseDragUpContinuous
    case normalMouseDragLeftContinuous
    case normalMouseDragRightContinuous
    case normalMouseLongPress
    case normalMouseButtonRelease
    case normalMouseButtonQuickRelease
    case normalMouseButtonReleaseAfterLongPress
    case touchBarOneFingerSwipeLeft
    case touchBarOneFingerSwipeRight
    case touchBarTwoFingerSwipeLeft
    case touchBarTwoFingerSwipeRight
    case touchBarThreeFingerSwipeLeft
    case touchBarThreeFingerSwipeRight
    case touchBarFourFingerSwipeLeft
    case touchBarFourFingerSwipeRight
    case touchBarItem
    case keyboardShortcutTrigger
    case keySequence
    case keyRemap
    case mouseToTopLeftCorner
    case mouseToTopRightCorner
    case mouseToBottomLeftCorner
    case mouseToBottomRightCorner
    case mouseAwayFromTopLeftCorner
    case mouseAwayFromTopRightCorner
    case mouseAwayFromBottomLeftCorner
    case mouseAwayFromBottomRightCorner
    case mouseToLeftScreenEdge
    case mouseToRightScreenEdge
    case mouseToTopScreenEdge
    case mouseToBottomScreenEdge
    case mouseAwayFromLeftScreenEdge
    case mouseAwayFromRightScreenEdge
    case mouseAwayFromTopScreenEdge
    case mouseAwayFromBottomScreenEdge
    case doubleClickWindowTitlebar
    case doubleClickMacMenubar
    case leftClickRedWindowButton
    case leftClickOrangeWindowButton
    case leftClickGreenWindowButton
    case leftClickFullScreenButton
    case rightClickRedWindowButton
    case rightClickOrangeWindowButton
    case rightClickGreenWindowButton
    case rightClickFullScreenButton
    case otherClickRedWindowButton
    case otherClickOrangeWindowButton
    case otherClickGreenWindowButton
    case otherClickFullScreenButton
    case clickNotch
    case doubleClickNotch
    case rightClickNotch
    case moveMouseToNotch
    case moveMouseAwayFromNotch
    case moveMouseAwayFromNotchAndMenubar
    case notchBarItem
    case floatingMenuItem
    case streamDeckButton
    case streamDeckTouchLCD
    case streamDeckDial1RotateLeft
    case streamDeckDial2RotateLeft
    case streamDeckDial3RotateLeft
    case streamDeckDial4RotateLeft
    case streamDeckDial1RotateRight
    case streamDeckDial2RotateRight
    case streamDeckDial3RotateRight
    case streamDeckDial4RotateRight
    case streamDeckDial1Press
    case streamDeckDial2Press
    case streamDeckDial3Press
    case streamDeckDial4Press
    case streamDeckDial1DoublePress
    case streamDeckDial2DoublePress
    case streamDeckDial3DoublePress
    case streamDeckDial4DoublePress
    case streamDeckDockSwipeToLeftHalf
    case streamDeckDockSwipeToRightHalf
    case midiTrigger
    case genericDeviceAnalyzer
    case genericDeviceTrigger
    case genericDeviceCommand
    case ambientLightBelow
    case ambientLightAbove
    case ambientLightAbruptChange
    case lidAngleBelow
    case lidAngleAbove
    case lidAngleAbruptChange
    case accelerometerXAbove
    case accelerometerXBelow
    case accelerometerYAbove
    case accelerometerYBelow
    case accelerometerZAbove
    case accelerometerZBelow
    case accelerometerShake
    case accelerometerLightTap
    case accelerometerKnock
    case accelerometerHardHit
    case batteryBelow
    case batteryAbove
    case batteryConnectedToAC
    case batteryRunningOnBattery
    case wifiDidConnect
    case wifiDidDisconnect
    case appDidLaunch
    case appDidActivate
    case appDidDeactivate
    case appDidTerminate
    case appDidChange
    case switchToApplication
    case focusedWindowDidChange
    case focusedWindowOrTitleDidChange
    case switchToWindow
    case specificAppDidCreateWindow
    case specificAppDidDestroyWindow
    case beforeMacGoesToSleep
    case afterMacWakesFromSleep
    case didCloseLid
    case didOpenLid
    case didLockScreen
    case didUnlockScreen
    case didStartScreenSaver
    case didStopScreenSaver
    case activeSpaceDidChange
    case spotlightDidShow
    case spotlightDidHide
    case screenDidConnect
    case screenDidDisconnect
    case usbDeviceDidConnect
    case usbDeviceDidDisconnect
    case bluetoothDeviceDidConnect
    case bluetoothDeviceDidDisconnect
    case bluetoothLEDeviceCameClose
    case bluetoothLEDeviceWentAway
    case bluetoothLEDeviceOutOfRange
    case bluetoothLEDeviceInRangeAgain
    case receivedDistributedNotification
    case receivedWorkspaceNotification
    case fileDidChange
    case inputSourceChanged
    case didOpenURL
    case textSelectionDidChange
    case clipboardContentsChanged
    case clipboardManagerDidAddItem
    case variableValueChanged
    case dynamicJSVariable
    case audioOutputChanged
    case audioInputChanged
    case powerModeDidChange
    case userNotificationDidShow
    case scriptOutputChanged
    case advancedTriggerConditionChanged
    case dateTimeBased
    case launchOnMachine
    case conditionalActivationGroupActivated
    case conditionalActivationGroupDeactivated
    case bttMobileAppDidConnect
    case bttMobileAppDidDisconnect
    case dockIcon
    case finderContextMenu
    case inputTextReceived
    case logitechCraftCrownTap
    case logitechCraftCrownPressDown
    case logitechCraftCrownPressUp
    case logitechCraftCrownRotateLeftSmooth
    case logitechCraftCrownRotateRightSmooth
    case logitechCraftCrownRotateLeftRatchet
    case logitechCraftCrownRotateRightRatchet
    case triggerPlugin
    case helloAIAssistant
    case scheduledAITrigger
    case helloAICustomSkill
    case helloAIConfigurationAssistant
    case customAIAgent
    case customAIContext
    case reusableNamedTrigger
    case launcherSimpleJSONItem
    case menuBarIcon
    case menuBarIconAppleScript
    case menuBarIconShellScript
    case menuBarIconAlwaysHidden
    case siriRemoteVolumeUp
    case siriRemoteVolumeDown
    case siriRemoteSiri
    case siriRemotePlayPause
    case siriRemoteTVScreen
    case siriRemoteMenu
    case siriRemoteVolumeUpRelease
    case siriRemoteVolumeDownRelease
    case siriRemoteSiriRelease
    case siriRemotePlayPauseRelease
    case siriRemoteTVScreenRelease
    case siriRemoteMenuRelease
    case siriRemoteVolumeUpHold
    case siriRemoteVolumeDownHold
    case siriRemoteSiriHold
    case siriRemotePlayPauseHold
    case siriRemoteTVScreenHold
    case siriRemoteMenuHold
    case siriRemoteTouchpadClick
    case siriRemoteTouchpadClickRelease
    case siriRemoteTouchpadClickHold
    case siriRemoteTouchpadSwipeLeft
    case siriRemoteTouchpadSwipeLeftRelease
    case siriRemoteTouchpadSwipeRight
    case siriRemoteTouchpadSwipeRightRelease
    case siriRemoteTouchpadSwipeUp
    case siriRemoteTouchpadSwipeUpRelease
    case siriRemoteTouchpadSwipeDown
    case siriRemoteTouchpadSwipeDownRelease
    case siriRemoteTouchpadTap
    case siriRemoteTouchpadTapRelease
    case siriRemoteTouchpadClickLeft
    case siriRemoteTouchpadClickLeftRelease
    case siriRemoteTouchpadClickRight
    case siriRemoteTouchpadClickRightRelease
    case siriRemoteTouchpadClickTop
    case siriRemoteTouchpadClickTopRelease
    case siriRemoteTouchpadClickBottom
    case siriRemoteTouchpadClickBottomRelease
    case siriRemoteTouchpadTapLeft
    case siriRemoteTouchpadTapLeftRelease
    case siriRemoteTouchpadTapRight
    case siriRemoteTouchpadTapRightRelease
    case siriRemoteTouchpadTapTop
    case siriRemoteTouchpadTapTopRelease
    case siriRemoteTouchpadTapBottom
    case siriRemoteTouchpadTapBottomRelease
    case siriRemoteTouchpadClickHoldLeft
    case siriRemoteTouchpadClickHoldRight
    case siriRemoteTouchpadClickHoldTop
    case siriRemoteTouchpadClickHoldBottom
    case siriRemoteButtonLeft
    case siriRemoteButtonLeftRelease
    case siriRemoteButtonRight
    case siriRemoteButtonRightRelease
    case siriRemoteButtonUp
    case siriRemoteButtonUpRelease
    case siriRemoteButtonDown
    case siriRemoteButtonDownRelease
    case siriRemotePower
    case siriRemotePowerRelease
    case siriRemoteButtonLeftHold
    case siriRemoteButtonRightHold
    case siriRemoteButtonUpHold
    case siriRemoteButtonDownHold
    case siriRemotePowerHold
    case siriRemoteMute
    case siriRemoteMuteRelease
    case siriRemoteMuteHold
    case oneFingerSwipeLeft
    case oneFingerSwipeRight
    case oneFingerSwipeUp
    case oneFingerSwipeDown
    case oneFingerCircleClockwise
    case oneFingerCircleCounterClockwise
    case singleFingerForceClick
    case twoFingerTouchStart
    case twoFingerLongTouch
    case twoFingerTap
    case twoFingerDoubleTap
    case twoFingerClick
    case twoFingerForceClick
    case twoFingerClickLeftFingerHarder
    case twoFingerClickRightFingerHarder
    case twoFingerClickBothFingersSame
    case twoFingerForceClickLeftFingerHarder
    case twoFingerForceClickRightFingerHarder
    case twoFingerSwipeLeft
    case twoFingerSwipeRight
    case twoFingerSwipeUp
    case twoFingerSwipeDown
    case twoFingerSwipeFromLeftEdge
    case twoFingerSwipeFromRightEdge
    case twoFingerSwipeFromTopEdge
    case twoFingerSwipeFromBottomEdge
    case twoFingerPinchIn
    case twoFingerPinchOut
    case threeFingerTouchStart
    case threeFingerLongTouch
    case threeFingerTap
    case threeFingerTapTop
    case threeFingerTapBottom
    case threeFingerDoubleTap
    case threeFingerClick
    case threeFingerClickHold
    case threeFingerForceClick
    case threeFingerClickLeftFingerHarder
    case threeFingerClickMiddleFingerHarder
    case threeFingerClickRightFingerHarder
    case threeFingerForceClickLeftFingerHarder
    case threeFingerForceClickMiddleFingerHarder
    case threeFingerForceClickRightFingerHarder
    case threeFingerPinchIn
    case threeFingerPinchOut
    case threeFingerDragging
    case threeFingerSwipeDown
    case threeFingerSwipeLeft
    case threeFingerSwipeRight
    case threeFingerSwipeUp
    case fourFingerTouchStart
    case fourFingerLongTouch
    case fourFingerTap
    case fourFingerDoubleTap
    case fourFingerClick
    case fourFingerClickHold
    case fourFingerForceClick
    case fourFingerSwipeUp
    case fourFingerSwipeDown
    case fourFingerSwipeLeft
    case fourFingerSwipeRight
    case fourFingerPinchIn
    case fourFingerPinchOut
    case fiveFingerTouchStart
    case fiveFingerLongTouch
    case fiveFingerTap
    case fiveFingerClick
    case fiveFingerForceClick
    case fiveFingerSwipeLeft
    case fiveFingerSwipeRight
    case fiveFingerSwipeDown
    case fiveFingerSwipeUp
    case fiveFingerPinchIn
    case fiveFingerPinchOut
    case fiveFingerTouchMove
    case rotateLeft
    case rotateRight
    case oneFingerTapUpperRight
    case oneFingerTapUpperLeft
    case oneFingerTapLeftSide
    case oneFingerTapRightSide
    case oneFingerTapRightSideMiddle
    case oneFingerTapTop
    case oneFingerTapBottom
    case oneFingerTapLeftSideMiddle
    case oneFingerTapBottomLeft
    case oneFingerTapBottomRight
    case cornerClickBottomLeft
    case cornerClickBottomRight
    case cornerClickTopLeft
    case cornerClickTopRight
    case cornerForceClickTopLeft
    case cornerForceClickTopRight
    case cornerForceClickBottomLeft
    case cornerForceClickBottomRight
    case oneFingerSwipeUpOnLeftEdge
    case oneFingerSwipeDownOnLeftEdge
    case oneFingerSwipeUpOnRightEdge
    case oneFingerSwipeDownOnRightEdge
    case oneFingerSwipeLeftOnTopEdge
    case oneFingerSwipeRightOnTopEdge
    case oneFingerSwipeLeftOnBottomEdge
    case oneFingerSwipeRightOnBottomEdge
    case twoFingerSwipeUpOnLeftEdge
    case twoFingerSwipeDownOnLeftEdge
    case twoFingerSwipeUpOnRightEdge
    case twoFingerSwipeDownOnRightEdge
    case twoFingerSwipeLeftOnTopEdge
    case twoFingerSwipeRightOnTopEdge
    case twoFingerSwipeLeftOnBottomEdge
    case twoFingerSwipeRightOnBottomEdge
    case triangleSwipeTopLeftCorner
    case triangleSwipeTopRightCorner
    case triangleSwipeBottomLeftCorner
    case triangleSwipeBottomRightCorner
    case wholeHandTap
    case customTapSequence
    case firstTouchThenRelease
    case customDrawing
    case threeFingerDrawing
    case fourFingerDrawing
    case fiveFingerDrawing
    case threeFingerClickSwipeLeft
    case threeFingerClickSwipeRight
    case threeFingerClickSwipeUp
    case threeFingerClickSwipeDown

    public var displayName: String {
        switch self {
        case .tipTapRight: "TipTap Right"
        case .tipTapLeft: "TipTap Left"
        case .tipTapRightTwoFinger: "TipTap Right (2 Fingers)"
        case .tipTapLeftTwoFinger: "TipTap Left (2 Fingers)"
        case .tipTapMiddle: "TipTap Middle"
        case .tipTapLeftThreeFinger: "TipTap Left (3 Fingers)"
        case .tipTapRightThreeFinger: "TipTap Right (3 Fingers)"
        case .tipTapLeftFourFinger: "TipTap Left (4 Fingers)"
        case .tipTapRightFourFinger: "TipTap Right (4 Fingers)"
        case .tipSwipeLeftFingerDown: "TipSwipe Left Finger Down"
        case .tipSwipeLeftFingerUp: "TipSwipe Left Finger Up"
        case .tipSwipeLeftFingerRight: "TipSwipe Left Finger Right"
        case .tipSwipeLeftFingerLeft: "TipSwipe Left Finger Left"
        case .releaseLastFinger: "Release Last Finger"
        case .releaseLastFingerAfterOneFinger: "Release Last Finger After 1 Finger"
        case .releaseLastFingerAfterTwoFingers: "Release Last Finger After 2 Fingers"
        case .releaseLastFingerAfterThreeFingers: "Release Last Finger After 3 Fingers"
        case .releaseLastFingerAfterFourFingers: "Release Last Finger After 4 Fingers"
        case .releaseLastFingerAfterFiveFingers: "Release Last Finger After 5 Fingers"
        case .magicMouseOneFingerTouchTop: "Magic Mouse 1 Finger Touch Top"
        case .magicMouseTwoFingerTouchTop: "Magic Mouse 2 Finger Touch Top"
        case .magicMouseThreeFingerTouchTop: "Magic Mouse 3 Finger Touch Top"
        case .oneFingerTouchStart: "1 Finger Touch Start"
        case .oneFingerLongTouch: "1 Finger Long Touch"
        case .oneFingerTap: "1 Finger Tap"
        case .oneFingerDoubleTap: "1 Finger Double-Tap"
        case .magicMouseOneFingerTapLeft: "Magic Mouse 1 Finger Tap Left"
        case .magicMouseOneFingerTapRight: "Magic Mouse 1 Finger Tap Right"
        case .magicMouseOneFingerMiddleClick: "Magic Mouse 1 Finger Middle Click"
        case .magicMouseOneFingerTapMiddle: "Magic Mouse 1 Finger Tap Middle"
        case .magicMouseOneFingerTapAboveApple: "Magic Mouse 1 Finger Tap Above Apple"
        case .magicMouseScrollUp: "Magic Mouse Scroll Up"
        case .magicMouseScrollDown: "Magic Mouse Scroll Down"
        case .trackpadScrollUp: "Trackpad Scroll Up"
        case .trackpadScrollDown: "Trackpad Scroll Down"
        case .normalMouseScrollDown: "Mouse Scroll Down"
        case .normalMouseScrollUp: "Mouse Scroll Up"
        case .normalMouseScrollLeft: "Mouse Scroll Left"
        case .normalMouseScrollRight: "Mouse Scroll Right"
        case .normalMouseFirstScrollDown: "Mouse First Scroll Down"
        case .normalMouseFirstScrollUp: "Mouse First Scroll Up"
        case .normalMouseFirstScrollLeft: "Mouse First Scroll Left"
        case .normalMouseFirstScrollRight: "Mouse First Scroll Right"
        case .normalMouseClick: "Mouse Click"
        case .normalMouseDoubleClick: "Mouse Double Click"
        case .normalMouseTripleClick: "Mouse Triple Click"
        case .normalMouseQuadrupleClick: "Mouse Quadruple Click"
        case .normalMouseButtonCombo: "Mouse Button Combo"
        case .normalMouseDragDown: "Mouse Drag Down"
        case .normalMouseDragUp: "Mouse Drag Up"
        case .normalMouseDragLeft: "Mouse Drag Left"
        case .normalMouseDragRight: "Mouse Drag Right"
        case .normalMouseDragDownContinuous: "Mouse Drag Down Continuous"
        case .normalMouseDragUpContinuous: "Mouse Drag Up Continuous"
        case .normalMouseDragLeftContinuous: "Mouse Drag Left Continuous"
        case .normalMouseDragRightContinuous: "Mouse Drag Right Continuous"
        case .normalMouseLongPress: "Mouse Long Press"
        case .normalMouseButtonRelease: "Mouse Button Release"
        case .normalMouseButtonQuickRelease: "Mouse Button Quick Release"
        case .normalMouseButtonReleaseAfterLongPress: "Mouse Button Release After Long Press"
        case .touchBarOneFingerSwipeLeft: "Touch Bar 1 Finger Swipe Left"
        case .touchBarOneFingerSwipeRight: "Touch Bar 1 Finger Swipe Right"
        case .touchBarTwoFingerSwipeLeft: "Touch Bar 2 Finger Swipe Left"
        case .touchBarTwoFingerSwipeRight: "Touch Bar 2 Finger Swipe Right"
        case .touchBarThreeFingerSwipeLeft: "Touch Bar 3 Finger Swipe Left"
        case .touchBarThreeFingerSwipeRight: "Touch Bar 3 Finger Swipe Right"
        case .touchBarFourFingerSwipeLeft: "Touch Bar 4 Finger Swipe Left"
        case .touchBarFourFingerSwipeRight: "Touch Bar 4 Finger Swipe Right"
        case .touchBarItem: "Touch Bar Item"
        case .keyboardShortcutTrigger: "Keyboard Shortcut Trigger"
        case .keySequence: "Key Sequence"
        case .keyRemap: "Key Remap"
        case .mouseToTopLeftCorner: "Mouse To Top Left Corner"
        case .mouseToTopRightCorner: "Mouse To Top Right Corner"
        case .mouseToBottomLeftCorner: "Mouse To Bottom Left Corner"
        case .mouseToBottomRightCorner: "Mouse To Bottom Right Corner"
        case .mouseAwayFromTopLeftCorner: "Mouse Away From Top Left Corner"
        case .mouseAwayFromTopRightCorner: "Mouse Away From Top Right Corner"
        case .mouseAwayFromBottomLeftCorner: "Mouse Away From Bottom Left Corner"
        case .mouseAwayFromBottomRightCorner: "Mouse Away From Bottom Right Corner"
        case .mouseToLeftScreenEdge: "Mouse To Left Screen Edge"
        case .mouseToRightScreenEdge: "Mouse To Right Screen Edge"
        case .mouseToTopScreenEdge: "Mouse To Top Screen Edge"
        case .mouseToBottomScreenEdge: "Mouse To Bottom Screen Edge"
        case .mouseAwayFromLeftScreenEdge: "Mouse Away From Left Screen Edge"
        case .mouseAwayFromRightScreenEdge: "Mouse Away From Right Screen Edge"
        case .mouseAwayFromTopScreenEdge: "Mouse Away From Top Screen Edge"
        case .mouseAwayFromBottomScreenEdge: "Mouse Away From Bottom Screen Edge"
        case .doubleClickWindowTitlebar: "Doubleclick Window Titlebar"
        case .doubleClickMacMenubar: "Doubleclick Mac Menubar"
        case .leftClickRedWindowButton: "Leftclick Red Window Button"
        case .leftClickOrangeWindowButton: "Leftclick Orange Window Button"
        case .leftClickGreenWindowButton: "Leftclick Green Window Button"
        case .leftClickFullScreenButton: "Leftclick Full Screen Button"
        case .rightClickRedWindowButton: "Rightclick Red Window Button"
        case .rightClickOrangeWindowButton: "Rightclick Orange Window Button"
        case .rightClickGreenWindowButton: "Rightclick Green Window Button"
        case .rightClickFullScreenButton: "Rightclick Full Screen Button"
        case .otherClickRedWindowButton: "Other Click Red Window Button"
        case .otherClickOrangeWindowButton: "Other Click Orange Window Button"
        case .otherClickGreenWindowButton: "Other Click Green Window Button"
        case .otherClickFullScreenButton: "Other Click Full Screen Button"
        case .clickNotch: "Click Notch"
        case .doubleClickNotch: "Double Click Notch"
        case .rightClickNotch: "Right Click Notch"
        case .moveMouseToNotch: "Move Mouse To Notch"
        case .moveMouseAwayFromNotch: "Move Mouse Away From Notch"
        case .moveMouseAwayFromNotchAndMenubar: "Move Mouse Away From Notch And Menubar"
        case .notchBarItem: "Notch Bar Item"
        case .floatingMenuItem: "Floating Menu Item"
        case .streamDeckButton: "Stream Deck Button"
        case .streamDeckTouchLCD: "Stream Deck Touch LCD"
        case .streamDeckDial1RotateLeft: "Stream Deck Dial 1 Rotate Left"
        case .streamDeckDial2RotateLeft: "Stream Deck Dial 2 Rotate Left"
        case .streamDeckDial3RotateLeft: "Stream Deck Dial 3 Rotate Left"
        case .streamDeckDial4RotateLeft: "Stream Deck Dial 4 Rotate Left"
        case .streamDeckDial1RotateRight: "Stream Deck Dial 1 Rotate Right"
        case .streamDeckDial2RotateRight: "Stream Deck Dial 2 Rotate Right"
        case .streamDeckDial3RotateRight: "Stream Deck Dial 3 Rotate Right"
        case .streamDeckDial4RotateRight: "Stream Deck Dial 4 Rotate Right"
        case .streamDeckDial1Press: "Stream Deck Dial 1 Press"
        case .streamDeckDial2Press: "Stream Deck Dial 2 Press"
        case .streamDeckDial3Press: "Stream Deck Dial 3 Press"
        case .streamDeckDial4Press: "Stream Deck Dial 4 Press"
        case .streamDeckDial1DoublePress: "Stream Deck Dial 1 Double Press"
        case .streamDeckDial2DoublePress: "Stream Deck Dial 2 Double Press"
        case .streamDeckDial3DoublePress: "Stream Deck Dial 3 Double Press"
        case .streamDeckDial4DoublePress: "Stream Deck Dial 4 Double Press"
        case .streamDeckDockSwipeToLeftHalf: "Stream Deck Dock Swipe To Left Half"
        case .streamDeckDockSwipeToRightHalf: "Stream Deck Dock Swipe To Right Half"
        case .midiTrigger: "MIDI Trigger"
        case .genericDeviceAnalyzer: "Generic Device Analyzer"
        case .genericDeviceTrigger: "Generic Device Trigger"
        case .genericDeviceCommand: "Generic Device Command"
        case .ambientLightBelow: "Ambient Light Below"
        case .ambientLightAbove: "Ambient Light Above"
        case .ambientLightAbruptChange: "Ambient Light Abrupt Change"
        case .lidAngleBelow: "Lid Angle Below"
        case .lidAngleAbove: "Lid Angle Above"
        case .lidAngleAbruptChange: "Lid Angle Abrupt Change"
        case .accelerometerXAbove: "Accelerometer X Above"
        case .accelerometerXBelow: "Accelerometer X Below"
        case .accelerometerYAbove: "Accelerometer Y Above"
        case .accelerometerYBelow: "Accelerometer Y Below"
        case .accelerometerZAbove: "Accelerometer Z Above"
        case .accelerometerZBelow: "Accelerometer Z Below"
        case .accelerometerShake: "Accelerometer Shake"
        case .accelerometerLightTap: "Accelerometer Light Tap"
        case .accelerometerKnock: "Accelerometer Knock"
        case .accelerometerHardHit: "Accelerometer Hard Hit"
        case .batteryBelow: "Battery Below"
        case .batteryAbove: "Battery Above"
        case .batteryConnectedToAC: "Battery Connected To AC"
        case .batteryRunningOnBattery: "Battery Running On Battery"
        case .wifiDidConnect: "WiFi Did Connect"
        case .wifiDidDisconnect: "WiFi Did Disconnect"
        case .appDidLaunch: "App Did Launch"
        case .appDidActivate: "App Did Activate"
        case .appDidDeactivate: "App Did Deactivate"
        case .appDidTerminate: "App Did Terminate"
        case .appDidChange: "App Did Change"
        case .switchToApplication: "Switch To Application"
        case .focusedWindowDidChange: "Focused Window Did Change"
        case .focusedWindowOrTitleDidChange: "Focused Window Or Title Did Change"
        case .switchToWindow: "Switch To Window"
        case .specificAppDidCreateWindow: "Specific App Did Create Window"
        case .specificAppDidDestroyWindow: "Specific App Did Destroy Window"
        case .beforeMacGoesToSleep: "Before Mac Goes To Sleep"
        case .afterMacWakesFromSleep: "After Mac Wakes From Sleep"
        case .didCloseLid: "Did Close Lid"
        case .didOpenLid: "Did Open Lid"
        case .didLockScreen: "Did Lock Screen"
        case .didUnlockScreen: "Did Unlock Screen"
        case .didStartScreenSaver: "Did Start Screen Saver"
        case .didStopScreenSaver: "Did Stop Screen Saver"
        case .activeSpaceDidChange: "Active Space Did Change"
        case .spotlightDidShow: "Spotlight Did Show"
        case .spotlightDidHide: "Spotlight Did Hide"
        case .screenDidConnect: "Screen Did Connect"
        case .screenDidDisconnect: "Screen Did Disconnect"
        case .usbDeviceDidConnect: "USB Device Did Connect"
        case .usbDeviceDidDisconnect: "USB Device Did Disconnect"
        case .bluetoothDeviceDidConnect: "Bluetooth Device Did Connect"
        case .bluetoothDeviceDidDisconnect: "Bluetooth Device Did Disconnect"
        case .bluetoothLEDeviceCameClose: "Bluetooth LE Device Came Close"
        case .bluetoothLEDeviceWentAway: "Bluetooth LE Device Went Away"
        case .bluetoothLEDeviceOutOfRange: "Bluetooth LE Device Out Of Range"
        case .bluetoothLEDeviceInRangeAgain: "Bluetooth LE Device In Range Again"
        case .receivedDistributedNotification: "Received Distributed Notification"
        case .receivedWorkspaceNotification: "Received Workspace Notification"
        case .fileDidChange: "File Did Change"
        case .inputSourceChanged: "Input Source Changed"
        case .didOpenURL: "Did Open URL"
        case .textSelectionDidChange: "Text Selection Did Change"
        case .clipboardContentsChanged: "Clipboard Contents Changed"
        case .clipboardManagerDidAddItem: "Clipboard Manager Did Add Item"
        case .variableValueChanged: "Variable Value Changed"
        case .dynamicJSVariable: "Dynamic JS Variable"
        case .audioOutputChanged: "Audio Output Changed"
        case .audioInputChanged: "Audio Input Changed"
        case .powerModeDidChange: "Power Mode Did Change"
        case .userNotificationDidShow: "User Notification Did Show"
        case .scriptOutputChanged: "Script Output Changed"
        case .advancedTriggerConditionChanged: "Advanced Trigger Condition Changed"
        case .dateTimeBased: "Date/Time Based"
        case .launchOnMachine: "Launch on Machine"
        case .conditionalActivationGroupActivated: "Conditional Activation Group Activated"
        case .conditionalActivationGroupDeactivated: "Conditional Activation Group Deactivated"
        case .bttMobileAppDidConnect: "BTT Mobile App Did Connect"
        case .bttMobileAppDidDisconnect: "BTT Mobile App Did Disconnect"
        case .dockIcon: "Dock Icon"
        case .finderContextMenu: "Finder Context Menu Extension"
        case .inputTextReceived: "Input Text Received"
        case .logitechCraftCrownTap: "Logitech Craft Crown Tap"
        case .logitechCraftCrownPressDown: "Logitech Craft Crown Press Down"
        case .logitechCraftCrownPressUp: "Logitech Craft Crown Press Up"
        case .logitechCraftCrownRotateLeftSmooth: "Logitech Craft Crown Rotate Left Smooth"
        case .logitechCraftCrownRotateRightSmooth: "Logitech Craft Crown Rotate Right Smooth"
        case .logitechCraftCrownRotateLeftRatchet: "Logitech Craft Crown Rotate Left Ratchet"
        case .logitechCraftCrownRotateRightRatchet: "Logitech Craft Crown Rotate Right Ratchet"
        case .triggerPlugin: "Trigger Plugin"
        case .helloAIAssistant: "h@llo.ai / AI Assistant"
        case .scheduledAITrigger: "Scheduled AI Trigger"
        case .helloAICustomSkill: "h@llo.ai / AI Custom Skill"
        case .helloAIConfigurationAssistant: "h@llo.ai / AI Configuration Assistant"
        case .customAIAgent: "Custom AI Agent"
        case .customAIContext: "Custom AI Context"
        case .reusableNamedTrigger: "Reusable Named Trigger"
        case .launcherSimpleJSONItem: "Launcher Simple JSON Item"
        case .menuBarIcon: "Menu Bar Icon"
        case .menuBarIconAppleScript: "Menu Bar Icon AppleScript"
        case .menuBarIconShellScript: "Menu Bar Icon Shell Script"
        case .menuBarIconAlwaysHidden: "Always Hidden Status Item"
        case .siriRemoteVolumeUp: "Siri Remote Volume Up"
        case .siriRemoteVolumeDown: "Siri Remote Volume Down"
        case .siriRemoteSiri: "Siri Remote Siri"
        case .siriRemotePlayPause: "Siri Remote Play/Pause"
        case .siriRemoteTVScreen: "Siri Remote TV/Screen"
        case .siriRemoteMenu: "Siri Remote Menu"
        case .siriRemoteVolumeUpRelease: "Siri Remote Volume Up Release"
        case .siriRemoteVolumeDownRelease: "Siri Remote Volume Down Release"
        case .siriRemoteSiriRelease: "Siri Remote Siri Release"
        case .siriRemotePlayPauseRelease: "Siri Remote Play/Pause Release"
        case .siriRemoteTVScreenRelease: "Siri Remote TV/Screen Release"
        case .siriRemoteMenuRelease: "Siri Remote Menu Release"
        case .siriRemoteVolumeUpHold: "Siri Remote Volume Up Hold"
        case .siriRemoteVolumeDownHold: "Siri Remote Volume Down Hold"
        case .siriRemoteSiriHold: "Siri Remote Siri Hold"
        case .siriRemotePlayPauseHold: "Siri Remote Play/Pause Hold"
        case .siriRemoteTVScreenHold: "Siri Remote TV/Screen Hold"
        case .siriRemoteMenuHold: "Siri Remote Menu Hold"
        case .siriRemoteTouchpadClick: "Siri Remote Touchpad Click"
        case .siriRemoteTouchpadClickRelease: "Siri Remote Touchpad Click Release"
        case .siriRemoteTouchpadClickHold: "Siri Remote Touchpad Click Hold"
        case .siriRemoteTouchpadSwipeLeft: "Siri Remote Touchpad Swipe Left"
        case .siriRemoteTouchpadSwipeLeftRelease: "Siri Remote Touchpad Swipe Left Release"
        case .siriRemoteTouchpadSwipeRight: "Siri Remote Touchpad Swipe Right"
        case .siriRemoteTouchpadSwipeRightRelease: "Siri Remote Touchpad Swipe Right Release"
        case .siriRemoteTouchpadSwipeUp: "Siri Remote Touchpad Swipe Up"
        case .siriRemoteTouchpadSwipeUpRelease: "Siri Remote Touchpad Swipe Up Release"
        case .siriRemoteTouchpadSwipeDown: "Siri Remote Touchpad Swipe Down"
        case .siriRemoteTouchpadSwipeDownRelease: "Siri Remote Touchpad Swipe Down Release"
        case .siriRemoteTouchpadTap: "Siri Remote Touchpad Tap"
        case .siriRemoteTouchpadTapRelease: "Siri Remote Touchpad Tap Release"
        case .siriRemoteTouchpadClickLeft: "Siri Remote Touchpad Click Left"
        case .siriRemoteTouchpadClickLeftRelease: "Siri Remote Touchpad Click Left Release"
        case .siriRemoteTouchpadClickRight: "Siri Remote Touchpad Click Right"
        case .siriRemoteTouchpadClickRightRelease: "Siri Remote Touchpad Click Right Release"
        case .siriRemoteTouchpadClickTop: "Siri Remote Touchpad Click Top"
        case .siriRemoteTouchpadClickTopRelease: "Siri Remote Touchpad Click Top Release"
        case .siriRemoteTouchpadClickBottom: "Siri Remote Touchpad Click Bottom"
        case .siriRemoteTouchpadClickBottomRelease: "Siri Remote Touchpad Click Bottom Release"
        case .siriRemoteTouchpadTapLeft: "Siri Remote Touchpad Tap Left"
        case .siriRemoteTouchpadTapLeftRelease: "Siri Remote Touchpad Tap Left Release"
        case .siriRemoteTouchpadTapRight: "Siri Remote Touchpad Tap Right"
        case .siriRemoteTouchpadTapRightRelease: "Siri Remote Touchpad Tap Right Release"
        case .siriRemoteTouchpadTapTop: "Siri Remote Touchpad Tap Top"
        case .siriRemoteTouchpadTapTopRelease: "Siri Remote Touchpad Tap Top Release"
        case .siriRemoteTouchpadTapBottom: "Siri Remote Touchpad Tap Bottom"
        case .siriRemoteTouchpadTapBottomRelease: "Siri Remote Touchpad Tap Bottom Release"
        case .siriRemoteTouchpadClickHoldLeft: "Siri Remote Touchpad Click Hold Left"
        case .siriRemoteTouchpadClickHoldRight: "Siri Remote Touchpad Click Hold Right"
        case .siriRemoteTouchpadClickHoldTop: "Siri Remote Touchpad Click Hold Top"
        case .siriRemoteTouchpadClickHoldBottom: "Siri Remote Touchpad Click Hold Bottom"
        case .siriRemoteButtonLeft: "Siri Remote Button Left"
        case .siriRemoteButtonLeftRelease: "Siri Remote Button Left Release"
        case .siriRemoteButtonRight: "Siri Remote Button Right"
        case .siriRemoteButtonRightRelease: "Siri Remote Button Right Release"
        case .siriRemoteButtonUp: "Siri Remote Button Up"
        case .siriRemoteButtonUpRelease: "Siri Remote Button Up Release"
        case .siriRemoteButtonDown: "Siri Remote Button Down"
        case .siriRemoteButtonDownRelease: "Siri Remote Button Down Release"
        case .siriRemotePower: "Siri Remote Power"
        case .siriRemotePowerRelease: "Siri Remote Power Release"
        case .siriRemoteButtonLeftHold: "Siri Remote Button Left Hold"
        case .siriRemoteButtonRightHold: "Siri Remote Button Right Hold"
        case .siriRemoteButtonUpHold: "Siri Remote Button Up Hold"
        case .siriRemoteButtonDownHold: "Siri Remote Button Down Hold"
        case .siriRemotePowerHold: "Siri Remote Power Hold"
        case .siriRemoteMute: "Siri Remote Mute"
        case .siriRemoteMuteRelease: "Siri Remote Mute Release"
        case .siriRemoteMuteHold: "Siri Remote Mute Hold"
        case .oneFingerSwipeLeft: "1 Finger Swipe Left"
        case .oneFingerSwipeRight: "1 Finger Swipe Right"
        case .oneFingerSwipeUp: "1 Finger Swipe Up"
        case .oneFingerSwipeDown: "1 Finger Swipe Down"
        case .oneFingerCircleClockwise: "1 Finger Circle Clockwise"
        case .oneFingerCircleCounterClockwise: "1 Finger Circle Counter-Clockwise"
        case .singleFingerForceClick: "Single Finger Force Click"
        case .twoFingerTouchStart: "2 Finger Touch Start"
        case .twoFingerLongTouch: "2 Finger Long Touch"
        case .twoFingerTap: "2 Finger Tap"
        case .twoFingerDoubleTap: "2 Finger Double-Tap"
        case .twoFingerClick: "2 Finger Click"
        case .twoFingerForceClick: "2 Finger Force Click"
        case .twoFingerClickLeftFingerHarder: "2 Finger Click (Left Finger Harder)"
        case .twoFingerClickRightFingerHarder: "2 Finger Click (Right Finger Harder)"
        case .twoFingerClickBothFingersSame: "2 Finger Click (Both Fingers Same)"
        case .twoFingerForceClickLeftFingerHarder: "2 Finger Force Click (Left Finger Harder)"
        case .twoFingerForceClickRightFingerHarder: "2 Finger Force Click (Right Finger Harder)"
        case .twoFingerSwipeLeft: "2 Finger Swipe Left"
        case .twoFingerSwipeRight: "2 Finger Swipe Right"
        case .twoFingerSwipeUp: "2 Finger Swipe Up"
        case .twoFingerSwipeDown: "2 Finger Swipe Down"
        case .twoFingerSwipeFromLeftEdge: "2 Finger Swipe From Left Edge"
        case .twoFingerSwipeFromRightEdge: "2 Finger Swipe From Right Edge"
        case .twoFingerSwipeFromTopEdge: "2 Finger Swipe From Top Edge"
        case .twoFingerSwipeFromBottomEdge: "2 Finger Swipe From Bottom Edge"
        case .twoFingerPinchIn: "2 Finger Pinch In"
        case .twoFingerPinchOut: "2 Finger Pinch Out"
        case .rotateLeft: "Rotate Left"
        case .rotateRight: "Rotate Right"
        case .threeFingerTouchStart: "3 Finger Touch Start"
        case .threeFingerLongTouch: "3 Finger Long Touch"
        case .threeFingerTap: "3 Finger Tap"
        case .threeFingerTapTop: "3 Finger Tap Top"
        case .threeFingerTapBottom: "3 Finger Tap Bottom"
        case .threeFingerDoubleTap: "3 Finger Double-Tap"
        case .threeFingerClick: "3 Finger Click"
        case .threeFingerClickHold: "3 Finger Click & Hold"
        case .threeFingerForceClick: "3 Finger Force Click"
        case .threeFingerClickLeftFingerHarder: "3 Finger Click (Left Finger Harder)"
        case .threeFingerClickMiddleFingerHarder: "3 Finger Click (Middle Finger Harder)"
        case .threeFingerClickRightFingerHarder: "3 Finger Click (Right Finger Harder)"
        case .threeFingerForceClickLeftFingerHarder: "3 Finger Force Click (Left Finger Harder)"
        case .threeFingerForceClickMiddleFingerHarder: "3 Finger Force Click (Middle Finger Harder)"
        case .threeFingerForceClickRightFingerHarder: "3 Finger Force Click (Right Finger Harder)"
        case .threeFingerPinchIn: "3 Finger Pinch In"
        case .threeFingerPinchOut: "3 Finger Pinch Out"
        case .threeFingerDragging: "3 Finger Dragging"
        case .threeFingerSwipeDown: "3 Finger Swipe Down"
        case .threeFingerSwipeLeft: "3 Finger Swipe Left"
        case .threeFingerSwipeRight: "3 Finger Swipe Right"
        case .threeFingerSwipeUp: "3 Finger Swipe Up"
        case .fourFingerTouchStart: "4 Finger Touch Start"
        case .fourFingerLongTouch: "4 Finger Long Touch"
        case .fourFingerTap: "4 Finger Tap"
        case .fourFingerDoubleTap: "4 Finger Double-Tap"
        case .fourFingerClick: "4 Finger Click"
        case .fourFingerClickHold: "4 Finger Click & Hold"
        case .fourFingerForceClick: "4 Finger Force Click"
        case .fourFingerSwipeUp: "4 Finger Swipe Up"
        case .fourFingerSwipeDown: "4 Finger Swipe Down"
        case .fourFingerSwipeLeft: "4 Finger Swipe Left"
        case .fourFingerSwipeRight: "4 Finger Swipe Right"
        case .fourFingerPinchIn: "4 Finger Pinch In"
        case .fourFingerPinchOut: "4 Finger Pinch Out"
        case .fiveFingerTouchStart: "5 Finger Touch Start"
        case .fiveFingerLongTouch: "5 Finger Long Touch"
        case .fiveFingerTap: "5 Finger Tap"
        case .fiveFingerClick: "5 Finger Click"
        case .fiveFingerForceClick: "5 Finger Force Click"
        case .fiveFingerSwipeLeft: "5 Finger Swipe Left"
        case .fiveFingerSwipeRight: "5 Finger Swipe Right"
        case .fiveFingerSwipeDown: "5 Finger Swipe Down"
        case .fiveFingerSwipeUp: "5 Finger Swipe Up"
        case .fiveFingerPinchIn: "5 Finger Pinch In"
        case .fiveFingerPinchOut: "5 Finger Pinch Out"
        case .fiveFingerTouchMove: "5 Finger Touch/Move"
        case .oneFingerTapUpperRight: "1 Finger Tap Upper Right"
        case .oneFingerTapUpperLeft: "1 Finger Tap Upper Left"
        case .oneFingerTapLeftSide: "1 Finger Tap Left Side"
        case .oneFingerTapRightSide: "1 Finger Tap Right Side"
        case .oneFingerTapRightSideMiddle: "1 Finger Tap Right Side Middle"
        case .oneFingerTapTop: "1 Finger Tap Top"
        case .oneFingerTapBottom: "1 Finger Tap Bottom"
        case .oneFingerTapLeftSideMiddle: "1 Finger Tap Left Side Middle"
        case .oneFingerTapBottomLeft: "1 Finger Tap Bottom Left"
        case .oneFingerTapBottomRight: "1 Finger Tap Bottom Right"
        case .cornerClickBottomLeft: "Corner Click Bottom Left"
        case .cornerClickBottomRight: "Corner Click Bottom Right"
        case .cornerClickTopLeft: "Corner Click Top Left"
        case .cornerClickTopRight: "Corner Click Top Right"
        case .cornerForceClickTopLeft: "Corner Force Click Top Left"
        case .cornerForceClickTopRight: "Corner Force Click Top Right"
        case .cornerForceClickBottomLeft: "Corner Force Click Bottom Left"
        case .cornerForceClickBottomRight: "Corner Force Click Bottom Right"
        case .oneFingerSwipeUpOnLeftEdge: "1 Finger Swipe Up on Left Edge"
        case .oneFingerSwipeDownOnLeftEdge: "1 Finger Swipe Down on Left Edge"
        case .oneFingerSwipeUpOnRightEdge: "1 Finger Swipe Up on Right Edge"
        case .oneFingerSwipeDownOnRightEdge: "1 Finger Swipe Down on Right Edge"
        case .oneFingerSwipeLeftOnTopEdge: "1 Finger Swipe Left on Top Edge"
        case .oneFingerSwipeRightOnTopEdge: "1 Finger Swipe Right on Top Edge"
        case .oneFingerSwipeLeftOnBottomEdge: "1 Finger Swipe Left on Bottom Edge"
        case .oneFingerSwipeRightOnBottomEdge: "1 Finger Swipe Right on Bottom Edge"
        case .twoFingerSwipeUpOnLeftEdge: "2 Finger Swipe Up on Left Edge"
        case .twoFingerSwipeDownOnLeftEdge: "2 Finger Swipe Down on Left Edge"
        case .twoFingerSwipeUpOnRightEdge: "2 Finger Swipe Up on Right Edge"
        case .twoFingerSwipeDownOnRightEdge: "2 Finger Swipe Down on Right Edge"
        case .twoFingerSwipeLeftOnTopEdge: "2 Finger Swipe Left on Top Edge"
        case .twoFingerSwipeRightOnTopEdge: "2 Finger Swipe Right on Top Edge"
        case .twoFingerSwipeLeftOnBottomEdge: "2 Finger Swipe Left on Bottom Edge"
        case .twoFingerSwipeRightOnBottomEdge: "2 Finger Swipe Right on Bottom Edge"
        case .triangleSwipeTopLeftCorner: "Triangle Swipe Top Left Corner"
        case .triangleSwipeTopRightCorner: "Triangle Swipe Top Right Corner"
        case .triangleSwipeBottomLeftCorner: "Triangle Swipe Bottom Left Corner"
        case .triangleSwipeBottomRightCorner: "Triangle Swipe Bottom Right Corner"
        case .wholeHandTap: "11 Finger Tap / Whole Hand"
        case .customTapSequence: "Custom Tap Sequence"
        case .firstTouchThenRelease: "First Touch X Fingers, Then Release Y Fingers"
        case .customDrawing: "Custom Drawing"
        case .threeFingerDrawing: "3 Finger Drawing"
        case .fourFingerDrawing: "4 Finger Drawing"
        case .fiveFingerDrawing: "5 Finger Drawing"
        case .threeFingerClickSwipeLeft: "3 Finger Clickswipe Left"
        case .threeFingerClickSwipeRight: "3 Finger Clickswipe Right"
        case .threeFingerClickSwipeUp: "3 Finger Clickswipe Up"
        case .threeFingerClickSwipeDown: "3 Finger Clickswipe Down"
        }
    }

}

public enum MouseClickButton: String, Codable, Hashable, Sendable {
    case left, right, middle, button3, button4, button5, button6, button7, button8
}

public enum MouseClickPhase: String, Codable, Hashable, Sendable {
    case click, down, up
}

public enum GestureAction: Codable, Hashable, Sendable {
    case keyboardShortcut([ShortcutKey])
    case targetedShortcut([ShortcutKey], target: String, activate: Bool)
    case commandLeftClick
    case mouseClick(MouseClickButton, clickCount: Int = 1, modifiers: [ShortcutKey] = [], phase: MouseClickPhase = .click)
    case appSwitcher

    public var displayName: String {
        switch self {
        case .keyboardShortcut(let keys): keys.map(\.displayName).joined(separator: " ")
        case .targetedShortcut(let keys, let target, _):
            "\(keys.map(\.displayName).joined(separator: " ")) → \(target)"
        case .commandLeftClick: "⌘ Click"
        case .mouseClick(let button, let clickCount, let modifiers, let phase):
            (modifiers.map(\.displayName) + [button.displayName, clickCount > 1 ? "x\(clickCount)" : phase.displayName])
                .joined(separator: " ")
        case .appSwitcher: "App Switcher"
        }
    }

}

private extension MouseClickButton {
    var displayName: String {
        switch self {
        case .left: "Left"
        case .right: "Right"
        case .middle: "Middle"
        case .button3: "Button 3"
        case .button4: "Button 4"
        case .button5: "Button 5"
        case .button6: "Button 6"
        case .button7: "Button 7"
        case .button8: "Button 8"
        }
    }
}

private extension MouseClickPhase {
    var displayName: String {
        switch self {
        case .click: "Click"
        case .down: "Down"
        case .up: "Up"
        }
    }
}

public struct GestureRule: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var appName: String
    public var appBundleID: String
    public var gesture: GestureKind
    public var action: GestureAction
    public var configuration: GestureConfiguration?
    public var requiredModifiers: Set<ModifierKey>
    public var touchDevice: TouchDeviceKind?
    public var isEnabled: Bool

    private enum CodingKeys: String, CodingKey {
        case id, appName, appBundleID, gesture, action, configuration, requiredModifiers, touchDevice, isEnabled
    }

    public init(
        id: UUID = UUID(),
        appName: String,
        appBundleID: String,
        gesture: GestureKind,
        action: GestureAction,
        configuration: GestureConfiguration? = nil,
        requiredModifiers: Set<ModifierKey> = [],
        touchDevice: TouchDeviceKind? = nil,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.appName = appName
        self.appBundleID = appBundleID
        self.gesture = gesture
        self.action = action
        self.configuration = configuration
        self.requiredModifiers = requiredModifiers
        self.touchDevice = touchDevice
        self.isEnabled = isEnabled
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        appName = try container.decode(String.self, forKey: .appName)
        appBundleID = try container.decode(String.self, forKey: .appBundleID)
        gesture = try container.decode(GestureKind.self, forKey: .gesture)
        action = try container.decode(GestureAction.self, forKey: .action)
        configuration = try container.decodeIfPresent(GestureConfiguration.self, forKey: .configuration)
        requiredModifiers = try container.decodeIfPresent(Set<ModifierKey>.self, forKey: .requiredModifiers) ?? []
        touchDevice = try container.decodeIfPresent(TouchDeviceKind.self, forKey: .touchDevice)
        isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? true
    }
}

extension GestureRule {
    var profileIdentity: ProfileRuleIdentity {
        ProfileRuleIdentity(
            appBundleID: appBundleID,
            gesture: gesture,
            configuration: configuration?.profileIdentity,
            requiredModifiers: requiredModifiers,
            touchDevice: touchDevice)
    }
}

struct ProfileRuleIdentity: Hashable {
    let appBundleID: String
    let gesture: GestureKind
    let configuration: GestureConfiguration?
    let requiredModifiers: Set<ModifierKey>
    let touchDevice: TouchDeviceKind?
}

public struct GestureConfiguration: Codable, Hashable, Sendable {
    public var longTouchDuration: Double?
    public var circleCompletion: Double?
    public var drawingName: String?
    public var drawingPoints: [DrawingPoint]?
    public var drawingMinimumScore: Double?
    public var drawingDirectionMatters: Bool?
    public var mouseButtonNumber: Int?
    public var mouseButtonNumbers: [Int]?
    public var firstTouchFingerCount: Int?
    public var releasedFingerCount: Int?
    public var customTapSequence: [Int]?
    public var midiTrigger: MIDITrigger?
    public var genericDeviceTrigger: GenericDeviceTrigger?
    public var sensorTrigger: SensorTrigger?
    public var batteryTrigger: BatteryTrigger?
    public var wifiTrigger: WiFiTrigger?
    public var applicationEventTrigger: ApplicationEventTrigger?
    public var systemEventTrigger: SystemEventTrigger?
    public var displayTrigger: DisplayTrigger?
    public var usbDeviceTrigger: USBDeviceTrigger?
    public var bluetoothDeviceTrigger: BluetoothDeviceTrigger?
    public var bleProximityTrigger: BLEProximityTrigger?
    public var distributedNotificationTrigger: DistributedNotificationTrigger?
    public var fileChangeTrigger: FileChangeTrigger?
    public var inputSourceTrigger: InputSourceTrigger?
    public var didOpenURLTrigger: DidOpenURLTrigger?
    public var dataTrigger: DataTrigger?
    public var variableTrigger: VariableTrigger?
    public var audioDeviceTrigger: AudioDeviceTrigger?
    public var powerModeTrigger: PowerModeTrigger?
    public var notificationTrigger: NotificationTrigger?
    public var scriptConditionTrigger: ScriptConditionTrigger?
    public var dateTimeTrigger: DateTimeTrigger?
    public var machineTrigger: MachineTrigger?
    public var conditionalActivationTrigger: ConditionalActivationTrigger?
    public var bttMobileTrigger: BTTMobileTrigger?
    public var dockIconTrigger: DockIconTrigger?
    public var finderContextMenuTrigger: FinderContextMenuTrigger?
    public var inputTextTrigger: InputTextTrigger?
    public var logitechCraftCrownTrigger: LogitechCraftCrownTrigger?
    public var triggerPlugin: TriggerPluginTrigger?
    public var aiTrigger: AITrigger?
    public var namedTrigger: NamedTrigger?
    public var menuBarIconTrigger: MenuBarIconTrigger?
    public var surfaceItemTrigger: SurfaceItemTrigger?
    public var streamDeckTrigger: StreamDeckTrigger?
    public var keyboardShortcutTrigger: KeyboardShortcutTrigger?
    public var keySequenceTrigger: KeySequenceTrigger?
    public var keyRemapTrigger: KeyRemapTrigger?
    public var screenPointerTrigger: ScreenPointerTrigger?
    public var windowPointerTrigger: WindowPointerTrigger?
    public var notchPointerTrigger: NotchPointerTrigger?

    public init(longTouchDuration: Double? = nil,
                circleCompletion: Double? = nil,
                drawingName: String? = nil,
                drawingPoints: [DrawingPoint]? = nil,
                drawingMinimumScore: Double? = nil,
                drawingDirectionMatters: Bool? = nil,
                mouseButtonNumber: Int? = nil,
                mouseButtonNumbers: [Int]? = nil,
                firstTouchFingerCount: Int? = nil,
                releasedFingerCount: Int? = nil,
                customTapSequence: [Int]? = nil,
                midiTrigger: MIDITrigger? = nil,
                genericDeviceTrigger: GenericDeviceTrigger? = nil,
                sensorTrigger: SensorTrigger? = nil,
                batteryTrigger: BatteryTrigger? = nil,
                wifiTrigger: WiFiTrigger? = nil,
                applicationEventTrigger: ApplicationEventTrigger? = nil,
                systemEventTrigger: SystemEventTrigger? = nil,
                displayTrigger: DisplayTrigger? = nil,
                usbDeviceTrigger: USBDeviceTrigger? = nil,
                bluetoothDeviceTrigger: BluetoothDeviceTrigger? = nil,
                bleProximityTrigger: BLEProximityTrigger? = nil,
                distributedNotificationTrigger: DistributedNotificationTrigger? = nil,
                fileChangeTrigger: FileChangeTrigger? = nil,
                inputSourceTrigger: InputSourceTrigger? = nil,
                didOpenURLTrigger: DidOpenURLTrigger? = nil,
                dataTrigger: DataTrigger? = nil,
                variableTrigger: VariableTrigger? = nil,
                audioDeviceTrigger: AudioDeviceTrigger? = nil,
                powerModeTrigger: PowerModeTrigger? = nil,
                notificationTrigger: NotificationTrigger? = nil,
                scriptConditionTrigger: ScriptConditionTrigger? = nil,
                dateTimeTrigger: DateTimeTrigger? = nil,
                machineTrigger: MachineTrigger? = nil,
                conditionalActivationTrigger: ConditionalActivationTrigger? = nil,
                bttMobileTrigger: BTTMobileTrigger? = nil,
                dockIconTrigger: DockIconTrigger? = nil,
                finderContextMenuTrigger: FinderContextMenuTrigger? = nil,
                inputTextTrigger: InputTextTrigger? = nil,
                logitechCraftCrownTrigger: LogitechCraftCrownTrigger? = nil,
                triggerPlugin: TriggerPluginTrigger? = nil,
                aiTrigger: AITrigger? = nil,
                namedTrigger: NamedTrigger? = nil,
                menuBarIconTrigger: MenuBarIconTrigger? = nil,
                surfaceItemTrigger: SurfaceItemTrigger? = nil,
                streamDeckTrigger: StreamDeckTrigger? = nil,
                keyboardShortcutTrigger: KeyboardShortcutTrigger? = nil,
                keySequenceTrigger: KeySequenceTrigger? = nil,
                keyRemapTrigger: KeyRemapTrigger? = nil,
                screenPointerTrigger: ScreenPointerTrigger? = nil,
                windowPointerTrigger: WindowPointerTrigger? = nil,
                notchPointerTrigger: NotchPointerTrigger? = nil) {
        self.longTouchDuration = longTouchDuration
        self.circleCompletion = circleCompletion
        self.drawingName = drawingName
        self.drawingPoints = drawingPoints
        self.drawingMinimumScore = drawingMinimumScore
        self.drawingDirectionMatters = drawingDirectionMatters
        self.mouseButtonNumber = mouseButtonNumber
        self.mouseButtonNumbers = mouseButtonNumbers?.sorted()
        self.firstTouchFingerCount = firstTouchFingerCount
        self.releasedFingerCount = releasedFingerCount
        self.customTapSequence = customTapSequence
        self.midiTrigger = midiTrigger
        self.genericDeviceTrigger = genericDeviceTrigger
        self.sensorTrigger = sensorTrigger
        self.batteryTrigger = batteryTrigger
        self.wifiTrigger = wifiTrigger
        self.applicationEventTrigger = applicationEventTrigger
        self.systemEventTrigger = systemEventTrigger
        self.displayTrigger = displayTrigger
        self.usbDeviceTrigger = usbDeviceTrigger
        self.bluetoothDeviceTrigger = bluetoothDeviceTrigger
        self.bleProximityTrigger = bleProximityTrigger
        self.distributedNotificationTrigger = distributedNotificationTrigger
        self.fileChangeTrigger = fileChangeTrigger
        self.inputSourceTrigger = inputSourceTrigger
        self.didOpenURLTrigger = didOpenURLTrigger
        self.dataTrigger = dataTrigger
        self.variableTrigger = variableTrigger
        self.audioDeviceTrigger = audioDeviceTrigger
        self.powerModeTrigger = powerModeTrigger
        self.notificationTrigger = notificationTrigger
        self.scriptConditionTrigger = scriptConditionTrigger
        self.dateTimeTrigger = dateTimeTrigger
        self.machineTrigger = machineTrigger
        self.conditionalActivationTrigger = conditionalActivationTrigger
        self.bttMobileTrigger = bttMobileTrigger
        self.dockIconTrigger = dockIconTrigger
        self.finderContextMenuTrigger = finderContextMenuTrigger
        self.inputTextTrigger = inputTextTrigger
        self.logitechCraftCrownTrigger = logitechCraftCrownTrigger
        self.triggerPlugin = triggerPlugin
        self.aiTrigger = aiTrigger
        self.namedTrigger = namedTrigger
        self.menuBarIconTrigger = menuBarIconTrigger
        self.surfaceItemTrigger = surfaceItemTrigger
        self.streamDeckTrigger = streamDeckTrigger
        self.keyboardShortcutTrigger = keyboardShortcutTrigger
        self.keySequenceTrigger = keySequenceTrigger
        self.keyRemapTrigger = keyRemapTrigger
        self.screenPointerTrigger = screenPointerTrigger
        self.windowPointerTrigger = windowPointerTrigger
        self.notchPointerTrigger = notchPointerTrigger
    }
}

extension GestureConfiguration {
    var profileIdentity: GestureConfiguration? {
        var value = self
        value.longTouchDuration = nil
        value.circleCompletion = nil
        return value == GestureConfiguration() ? nil : value
    }
}

public struct GestureProfile: Codable, Hashable, Sendable {
    private static let metalBundleIDs: Set<String> = ["com.ogura.metal", "com.ogura.metal.dev"]

    public var rules: [GestureRule]
    public var scrollModifiers: [ScrollModifierRule]

    public init(rules: [GestureRule] = [], scrollModifiers: [ScrollModifierRule] = []) {
        self.rules = rules
        self.scrollModifiers = scrollModifiers
    }

    enum CodingKeys: String, CodingKey {
        case rules
        case scrollModifiers
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        rules = try container.decode([GestureRule].self, forKey: .rules)
        scrollModifiers = try container.decodeIfPresent([ScrollModifierRule].self, forKey: .scrollModifiers) ?? []
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(rules, forKey: .rules)
        try container.encode(scrollModifiers, forKey: .scrollModifiers)
    }

    private static func earlyTipTapGestures(from rules: [GestureRule]) -> Set<GestureKind> {
        [GestureKind.tipTapRight, .tipTapLeft].reduce(into: Set<GestureKind>()) { result, gesture in
            let candidates = rules.filter { $0.gesture == gesture }
            guard !candidates.isEmpty,
                Set(candidates.map(\.appBundleID)).count == 1,
                candidates.allSatisfy({ $0.requiredModifiers.isEmpty && isSafeTabNavigation($0.action) })
            else { return }
            result.insert(gesture)
        }
    }

    private static func isSafeTabNavigation(_ action: GestureAction) -> Bool {
        action == .keyboardShortcut([.control, .tab])
            || action == .keyboardShortcut([.control, .shift, .tab])
    }

    public var recognitionConfiguration: GestureRecognizer.Configuration {
        let enabled = rules.filter(\.isEnabled)
        var longTouchDurations = [Int: TimeInterval]()
        for rule in enabled {
            guard let duration = rule.configuration?.longTouchDuration,
                let fingerCount = rule.gesture.longTouchFingerCount
            else { continue }
            if let existing = longTouchDurations[fingerCount] {
                longTouchDurations[fingerCount] = min(existing, duration)
            } else {
                longTouchDurations[fingerCount] = duration
            }
        }
        return GestureRecognizer.Configuration(
            longTouchDuration: 0.50,
            longTouchDurations: longTouchDurations,
            circleCompletion: enabled.compactMap(\.configuration?.circleCompletion).min() ?? 0.90,
            drawingTemplates: enabled.compactMap(\.drawingTemplate),
            drawingMinimumScore: enabled.compactMap(\.configuration?.drawingMinimumScore).min() ?? 0.70,
            firstTouchThenReleaseRules: enabled.compactMap(\.firstTouchThenReleaseRule),
            customTapSequences: enabled.compactMap(\.customTapSequence),
            immediateTipTapRecognition: enabled.contains { $0.gesture.usesTipTapRecognition } &&
                !enabled.contains { $0.gesture.usesTipSwipeRecognition },
            enabledTipTapGestures: Set(enabled.map(\.gesture).filter(\.usesTipTapRecognition)),
            enabledGestures: Set(enabled.map(\.gesture)),
            earlyTipTapGestures: Self.earlyTipTapGestures(from: enabled),
            fourFingerTipTapRecognition: enabled.contains { $0.gesture.usesFourFingerTipTapRecognition }
        )
    }

    public var hasNotchPointerRules: Bool {
        rules.contains { $0.isEnabled && $0.configuration?.notchPointerTrigger != nil }
    }

    public var hasScreenPointerRules: Bool {
        rules.contains { $0.isEnabled && $0.configuration?.screenPointerTrigger != nil }
    }

    public func matchingRule(
        for gesture: GestureKind,
        frontmostBundleID: String?,
        drawingName: String? = nil,
        activeModifiers: Set<ModifierKey> = [],
        mouseButtonNumber: Int? = nil,
        mouseButtonNumbers: [Int]? = nil,
        firstTouchFingerCount: Int? = nil,
        releasedFingerCount: Int? = nil,
        customTapSequence: [Int]? = nil,
        device: TouchDeviceKind? = nil
    ) -> GestureRule? {
        func firstMatchingRule(for candidate: GestureKind, bundleID: String?) -> GestureRule? {
            var best: GestureRule?
            for rule in rules
            where rule.matches(
                candidate,
                bundleID: bundleID,
                drawingName: drawingName,
                activeModifiers: activeModifiers,
                mouseButtonNumber: mouseButtonNumber,
                mouseButtonNumbers: mouseButtonNumbers,
                firstTouchFingerCount: firstTouchFingerCount,
                releasedFingerCount: releasedFingerCount,
                customTapSequence: customTapSequence,
                device: device)
            {
                let specificity = rule.touchDevice == device ? 1 : 0
                let bestSpecificity = best.map { $0.touchDevice == device ? 1 : 0 } ?? -1
                let modifierCount = rule.requiredModifiers.count
                let bestModifierCount = best?.requiredModifiers.count ?? -1
                if modifierCount > bestModifierCount || (modifierCount == bestModifierCount && specificity > bestSpecificity) {
                    best = rule
                }
            }
            return best
        }

        func firstMatchingRule(for candidate: GestureKind) -> GestureRule? {
            if let rule = firstMatchingRule(for: candidate, bundleID: frontmostBundleID) {
                return rule
            }
            guard !Self.metalBundleIDs.contains(frontmostBundleID ?? "") else { return nil }
            return firstMatchingRule(for: candidate, bundleID: "BT.G")
        }

        if let rule = firstMatchingRule(for: gesture) {
            return rule
        }
        for fallback in gesture.matchingFallbacks {
            if let rule = firstMatchingRule(for: fallback) { return rule }
        }
        return nil
    }

    public func merging(_ imported: GestureProfile) -> GestureProfile {
        var result = self
        var existingRules = Set(result.rules.map(\.profileIdentity))
        for rule in imported.rules where existingRules.insert(rule.profileIdentity).inserted {
            result.rules.append(rule)
        }
        result.scrollModifiers.append(contentsOf: imported.scrollModifiers.filter { !result.scrollModifiers.contains($0) })
        return result
    }

    public func scrollModifierPipeline(frontmostBundleID: String?, activeModifiers: Set<ModifierKey>) -> ScrollModifierPipeline {
        ScrollModifierPipeline(scrollModifiers
            .filter { $0.matches(bundleID: frontmostBundleID, activeModifiers: activeModifiers) }
            .map(\.modifier))
    }

    public static let defaultBTTProfile = GestureProfile(rules: [
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .tipTapRight, action: .keyboardShortcut([.control, .tab])),
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .tipTapLeft, action: .keyboardShortcut([.control, .shift, .tab])),
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .threeFingerSwipeDown, action: .keyboardShortcut([.control, .shift, .tab])),
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .threeFingerSwipeLeft, action: .keyboardShortcut([.control, .tab])),
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .tipTapMiddle, action: .keyboardShortcut([.command, .keyR])),
        .init(appName: "Google Chrome", appBundleID: "com.google.Chrome", gesture: .threeFingerTap, action: .keyboardShortcut([.shift, .command, .keyB])),
        .init(appName: "Global", appBundleID: "BT.G", gesture: .threeFingerSwipeLeft, action: .keyboardShortcut([.control, .shift, .leftArrow]), touchDevice: .trackpad),
        .init(appName: "Global", appBundleID: "BT.G", gesture: .threeFingerSwipeRight, action: .keyboardShortcut([.control, .shift, .rightArrow]), touchDevice: .trackpad),
        .init(appName: "Global", appBundleID: "BT.G", gesture: .threeFingerSwipeDown, action: .keyboardShortcut([.control, .shift, .downArrow]), touchDevice: .trackpad),
        .init(appName: "Global", appBundleID: "BT.G", gesture: .threeFingerSwipeUp, action: .keyboardShortcut([.control, .shift, .upArrow]), touchDevice: .trackpad),
        .init(appName: "Global", appBundleID: "BT.G", gesture: .threeFingerTap, action: .keyboardShortcut([.option, .return]), touchDevice: .trackpad),
    ])
}

public struct GestureProfileStore {
    private let profileKey: String
    private let importedKey: String
    private let importerVersionKey: String
    private let defaults: UserDefaults

    public init(profileKey: String = "gestureProfile.v1",
                importedKey: String = "didImportBTTGestures.v1",
                importerVersionKey: String = "bttImporterVersion.v1",
                defaults: UserDefaults = .standard) {
        self.profileKey = profileKey
        self.importedKey = importedKey
        self.importerVersionKey = importerVersionKey
        self.defaults = defaults
    }

    public var didImportBTT: Bool {
        defaults.bool(forKey: importedKey)
    }

    public var bttImporterVersion: Int {
        defaults.integer(forKey: importerVersionKey)
    }

    public func load() throws -> GestureProfile {
        guard let data = defaults.data(forKey: profileKey) else { return .defaultBTTProfile }
        return try JSONDecoder().decode(GestureProfile.self, from: data)
    }

    public func save(_ profile: GestureProfile) throws {
        let data = try JSONEncoder().encode(profile)
        defaults.set(data, forKey: profileKey)
    }

    public func markBTTImported(version: Int = BTTGestureImporter.currentImporterVersion) {
        defaults.set(true, forKey: importedKey)
        defaults.set(version, forKey: importerVersionKey)
    }
}

private extension GestureRule {
    var drawingTemplate: DrawingTemplate? {
        guard gesture == .customDrawing,
              let name = configuration?.drawingName,
              let points = configuration?.drawingPoints,
              points.count >= 2 else { return nil }
        return DrawingTemplate(name: name,
                               points: points.map(\.cgPoint),
                               directionMatters: configuration?.drawingDirectionMatters ?? true)
    }

    var firstTouchThenReleaseRule: FingerReleaseRule? {
        guard gesture == .firstTouchThenRelease,
              let first = configuration?.firstTouchFingerCount,
              let released = configuration?.releasedFingerCount else { return nil }
        return FingerReleaseRule(firstTouchFingerCount: first, releasedFingerCount: released)
    }

    var customTapSequence: [Int]? {
        guard gesture == .customTapSequence else { return nil }
        return configuration?.customTapSequence
    }

    func matches(
        _ candidate: GestureKind,
        bundleID: String?,
        drawingName: String?,
        activeModifiers: Set<ModifierKey>,
        mouseButtonNumber: Int?,
        mouseButtonNumbers: [Int]?,
        firstTouchFingerCount: Int?,
        releasedFingerCount: Int?,
        customTapSequence: [Int]?,
        device: TouchDeviceKind?
    ) -> Bool {
        guard isEnabled, gesture == candidate, appBundleID == bundleID,
            device == nil || touchDevice == nil || touchDevice == device,
            requiredModifiers.isSubset(of: activeModifiers)
        else { return false }
        if let expected = configuration?.mouseButtonNumber, expected != mouseButtonNumber { return false }
        if let expected = configuration?.mouseButtonNumbers, expected != mouseButtonNumbers?.sorted() { return false }
        if let expected = configuration?.firstTouchFingerCount, expected != firstTouchFingerCount { return false }
        if let expected = configuration?.releasedFingerCount, expected != releasedFingerCount { return false }
        if let expected = configuration?.customTapSequence, expected != customTapSequence { return false }
        guard candidate == .customDrawing, let drawingName else { return true }
        return configuration?.drawingName == drawingName
    }
}

private extension GestureKind {
    var longTouchFingerCount: Int? {
        switch self {
        case .oneFingerLongTouch: 1
        case .twoFingerLongTouch: 2
        case .threeFingerLongTouch: 3
        case .fourFingerLongTouch: 4
        case .fiveFingerLongTouch: 5
        default: nil
        }
    }

    var usesTipTapRecognition: Bool {
        switch self {
        case .tipTapRight, .tipTapLeft, .tipTapRightTwoFinger, .tipTapLeftTwoFinger,
             .tipTapMiddle, .tipTapLeftThreeFinger, .tipTapRightThreeFinger,
             .tipTapLeftFourFinger, .tipTapRightFourFinger:
            true
        default:
            false
        }
    }

    var usesFourFingerTipTapRecognition: Bool {
        switch self {
        case .tipTapLeftFourFinger, .tipTapRightFourFinger:
            true
        default:
            false
        }
    }

    var usesTipSwipeRecognition: Bool {
        switch self {
        case .tipSwipeLeftFingerDown, .tipSwipeLeftFingerUp,
             .tipSwipeLeftFingerRight, .tipSwipeLeftFingerLeft:
            true
        default:
            false
        }
    }
}

private extension GestureKind {
    var matchingFallbacks: [GestureKind] {
        switch self {
        case .twoFingerClickBothFingersSame:
            [.twoFingerClick]
        case .oneFingerTapUpperLeft, .oneFingerTapBottomLeft, .oneFingerTapLeftSideMiddle:
            [.oneFingerTapLeftSide, .oneFingerTap, .releaseLastFingerAfterOneFinger, .releaseLastFinger]
        case .oneFingerTapUpperRight, .oneFingerTapBottomRight, .oneFingerTapRightSideMiddle:
            [.oneFingerTapRightSide, .oneFingerTap, .releaseLastFingerAfterOneFinger, .releaseLastFinger]
        case .oneFingerTapLeftSide, .oneFingerTapRightSide,
            .oneFingerTapTop, .oneFingerTapBottom,
            .magicMouseOneFingerTapLeft, .magicMouseOneFingerTapRight,
             .magicMouseOneFingerTapMiddle, .magicMouseOneFingerTapAboveApple:
            [.oneFingerTap, .releaseLastFingerAfterOneFinger, .releaseLastFinger]
        case .oneFingerTap, .oneFingerDoubleTap, .magicMouseOneFingerMiddleClick:
            [.releaseLastFingerAfterOneFinger, .releaseLastFinger]
        case .twoFingerTap, .twoFingerDoubleTap:
            [.releaseLastFingerAfterTwoFingers, .releaseLastFinger]
        case .threeFingerTapTop, .threeFingerTapBottom:
            [.threeFingerTap, .releaseLastFingerAfterThreeFingers, .releaseLastFinger]
        case .threeFingerTap, .threeFingerDoubleTap:
            [.releaseLastFingerAfterThreeFingers, .releaseLastFinger]
        case .fourFingerTap, .fourFingerDoubleTap:
            [.releaseLastFingerAfterFourFingers, .releaseLastFinger]
        case .fiveFingerTap:
            [.releaseLastFingerAfterFiveFingers, .releaseLastFinger]
        case .releaseLastFingerAfterOneFinger, .releaseLastFingerAfterTwoFingers,
             .releaseLastFingerAfterThreeFingers, .releaseLastFingerAfterFourFingers,
             .releaseLastFingerAfterFiveFingers:
            [.releaseLastFinger]
        case .siriRemoteTouchpadClickLeft, .siriRemoteTouchpadClickRight,
             .siriRemoteTouchpadClickTop, .siriRemoteTouchpadClickBottom:
            [.siriRemoteTouchpadClick]
        case .siriRemoteTouchpadClickLeftRelease, .siriRemoteTouchpadClickRightRelease,
             .siriRemoteTouchpadClickTopRelease, .siriRemoteTouchpadClickBottomRelease:
            [.siriRemoteTouchpadClickRelease]
        case .siriRemoteTouchpadTapLeft, .siriRemoteTouchpadTapRight,
             .siriRemoteTouchpadTapTop, .siriRemoteTouchpadTapBottom:
            [.siriRemoteTouchpadTap]
        case .siriRemoteTouchpadTapLeftRelease, .siriRemoteTouchpadTapRightRelease,
             .siriRemoteTouchpadTapTopRelease, .siriRemoteTouchpadTapBottomRelease:
            [.siriRemoteTouchpadTapRelease]
        case .magicMouseOneFingerTouchTop:
            [.oneFingerTouchStart]
        case .magicMouseTwoFingerTouchTop:
            [.twoFingerTouchStart]
        case .magicMouseThreeFingerTouchTop:
            [.threeFingerTouchStart]
        case .touchBarOneFingerSwipeLeft:
            [.oneFingerSwipeLeft]
        case .touchBarOneFingerSwipeRight:
            [.oneFingerSwipeRight]
        case .touchBarTwoFingerSwipeLeft:
            [.twoFingerSwipeLeft]
        case .touchBarTwoFingerSwipeRight:
            [.twoFingerSwipeRight]
        case .touchBarThreeFingerSwipeLeft:
            [.threeFingerSwipeLeft]
        case .touchBarThreeFingerSwipeRight:
            [.threeFingerSwipeRight]
        case .touchBarFourFingerSwipeLeft:
            [.fourFingerSwipeLeft]
        case .touchBarFourFingerSwipeRight:
            [.fourFingerSwipeRight]
        default:
            []
        }
    }
}
