import CoreGraphics
import Foundation
import Testing
@testable import YubiGoCore

@Suite struct MultitouchGestureServiceTests {
    @Test @MainActor func hardwareClickFollowsOneFingerReleaseOnlyOnce() {
        let service = MultitouchGestureService.shared
        let previous = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previous) }
        MultitouchGestureService.updateProfile(GestureProfile(rules: [
            .init(appName: "Global", appBundleID: "BT.G", gesture: .tipTapRight,
                  action: .keyboardShortcut([.control, .tab]))
        ]))
        let anchor = TouchPoint(id: 1, x: 0.4, y: 0.5)
        let tap = TouchPoint(id: 2, x: 0.6, y: 0.5)
        func feed(_ time: Double, _ touches: [TouchPoint]) -> GestureKind? {
            service.matchedRule(for: TouchFrame(time: time, touches: touches), frontmostBundleID: "test")?.gesture
        }
        for time in [1.0, 1.4] {
            #expect(feed(time, [anchor]) == nil)
            #expect(feed(time + 0.10, [anchor, tap]) == nil)
            #expect(feed(time + 0.16, [anchor]) == .tipTapRight)
            #expect(service.consumeTipTapClick(type: .leftMouseDown, subtype: 0, time: time + 0.17, hardware: true))
            #expect(service.consumeTipTapClick(type: .leftMouseUp, subtype: 0, time: time + 0.18, hardware: true))
            #expect(!service.consumeTipTapClick(type: .leftMouseDown, subtype: 0, time: time + 0.19, hardware: true))
        }
    }

    @Test @MainActor func clickBeforeRecognitionResolvesToShortcutOrOriginalDrag() throws {
        let service = MultitouchGestureService.shared
        let previous = currentGestureProfile
        defer {
            service.resetClickTracking()
            MultitouchGestureService.updateProfile(previous)
        }
        let rule = GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .tipTapRight,
                               action: .keyboardShortcut([.control, .tab]))
        let anchor = TouchPoint(id: 1, x: 0.4, y: 0.5)
        let tap = TouchPoint(id: 2, x: 0.6, y: 0.5)
        var replayed: [CGEventType] = []
        func click(_ type: CGEventType, _ time: Double, x: CGFloat = 0) throws -> Bool {
            let event = try #require(CGEvent(mouseEventSource: nil, mouseType: type,
                                            mouseCursorPosition: CGPoint(x: x, y: 0), mouseButton: .left))
            event.timestamp = CGEvent.timestamp(forSeconds: time)
            event.setIntegerValueField(.mouseEventSubtype, value: 3)
            return service.filterClick(event) { replayed.append($0.type) }
        }
        func feed(_ time: Double, _ touches: [TouchPoint]) -> GestureKind? {
            service.matchedRule(for: TouchFrame(time: time, touches: touches), frontmostBundleID: "test")?.gesture
        }
        func begin() {
            MultitouchGestureService.updateProfile(GestureProfile(rules: [rule]))
            _ = feed(1, [anchor])
            _ = feed(1.1, [anchor, tap])
        }
        #expect(try !click(.leftMouseDown, 0.8))
        #expect(try !click(.leftMouseUp, 0.9))
        begin()
        #expect(try click(.leftMouseDown, 1.15))
        #expect(try click(.leftMouseUp, 1.155))
        #expect(feed(1.16, [anchor]) == .tipTapRight)
        #expect(try !click(.leftMouseDown, 1.18))
        #expect(try !click(.leftMouseUp, 1.19))
        #expect(replayed.isEmpty)

        begin()
        #expect(try click(.leftMouseDown, 1.15))
        #expect(feed(1.16, [anchor]) == .tipTapRight)
        #expect(try click(.leftMouseDragged, 1.165, x: 5))
        #expect(try click(.leftMouseUp, 1.17))
        #expect(replayed.isEmpty)

        begin()
        #expect(try click(.leftMouseDown, 1.15))
        #expect(try click(.leftMouseUp, 1.16))
        service.releaseClick { replayed.append($0.type) }
        #expect(replayed == [.leftMouseDown, .leftMouseUp])
        #expect(feed(1.21, [anchor]) == nil)
        replayed.removeAll()

        begin()
        #expect(try click(.leftMouseDown, 1.15))
        #expect(try !click(.leftMouseDragged, 1.16, x: 8))
        #expect(replayed == [.leftMouseDown])
        #expect(try !click(.leftMouseUp, 1.17, x: 8))
        #expect(feed(1.18, [anchor]) == nil)
    }

    @Test @MainActor func typingWhileClickIsHeldReplaysOriginalClickOnce() throws {
        let service = MultitouchGestureService.shared
        let previous = currentGestureProfile
        let previousTyping = service.typing
        defer {
            service.resetClickTracking()
            service.typing = previousTyping
            MultitouchGestureService.updateProfile(previous)
        }
        let anchor = TouchPoint(id: 1, x: 0.4, y: 0.5)
        let tap = TouchPoint(id: 2, x: 0.6, y: 0.5)
        var replayed: [CGEventType] = []
        func click(_ type: CGEventType, _ time: Double) throws -> Bool {
            let event = try #require(CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: .zero, mouseButton: .left))
            event.timestamp = CGEvent.timestamp(forSeconds: time)
            event.setIntegerValueField(.mouseEventSubtype, value: 3)
            return service.filterClick(event) { replayed.append($0.type) }
        }
        func feed(_ time: Double, _ touches: [TouchPoint]) -> GestureKind? {
            service.matchedRule(for: TouchFrame(time: time, touches: touches), frontmostBundleID: "test")?.gesture
        }
        for upBeforeTyping in [true, false] {
            replayed.removeAll()
            service.typing = TypingActivity()
            MultitouchGestureService.updateProfile(GestureProfile(rules: [
                .init(appName: "Global", appBundleID: "BT.G", gesture: .tipTapRight, action: .keyboardShortcut([.control, .tab]))
            ]))
            _ = feed(1, [anchor])
            _ = feed(1.1, [anchor, tap])
            #expect(try click(.leftMouseDown, 1.15))
            if upBeforeTyping { #expect(try click(.leftMouseUp, 1.155)) }
            service.typing.observe(type: .keyDown, keyCode: 12, sourcePID: 0, sourceState: 1, isRepeat: false,
                                   time: ProcessInfo.processInfo.systemUptime)
            #expect(feed(1.16, [anchor]) == nil)
            if !upBeforeTyping { #expect(try click(.leftMouseUp, 1.165)) }
            #expect(replayed.isEmpty)
            // 48msのタイマーが実イベントを送る前に、同期処理のまま記録用クロージャへ流す。
            for _ in 0..<2 { service.releaseClick { replayed.append($0.type) } }
            #expect(replayed == [.leftMouseDown, .leftMouseUp])
            #expect(feed(1.2, []) == nil)
        }
    }

    @Test @MainActor func heliumCloseTabConsumesOnlyTheMatchingTrackpadClick() {
        let service = MultitouchGestureService.shared
        let previous = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previous) }
        let bundle = "net.imput.helium"
        let close = GestureAction.keyboardShortcut([.command, .keyW])
        let anchors = [TouchPoint(id: 1, x: 0.58, y: 0.48), TouchPoint(id: 2, x: 0.42, y: 0.50)]
        let tap = TouchPoint(id: 3, x: 0.30, y: 0.52)
        func feed(_ time: Double, _ touches: [TouchPoint]) -> GestureAction? {
            service.matchedRule(for: TouchFrame(time: time, touches: touches),
                                frontmostBundleID: bundle, deviceID: 11)?.rule.action
        }
        func begin(_ action: GestureAction) {
            MultitouchGestureService.updateProfile(GestureProfile(rules: [
                .init(appName: "Helium", appBundleID: bundle, gesture: .tipTapLeftTwoFinger, action: action)
            ]))
            #expect(feed(1, anchors) == nil)
            #expect(feed(1.10, anchors + [tap]) == action)
            #expect(feed(1.16, anchors) == nil)
        }
        func consumed(_ type: CGEventType, _ time: Double, subtype: Int64 = 3, hardware: Bool = false) -> Bool {
            service.consumeTipTapClick(type: type, subtype: subtype, time: time, hardware: hardware)
        }

        begin(close)
        #expect(!consumed(.leftMouseDown, 1.15, subtype: 0))
        #expect(!consumed(.leftMouseUp, 1.16, subtype: 0))
        #expect(!consumed(.leftMouseUp, 1.16))
        #expect(!consumed(.rightMouseDown, 1.16))
        #expect(consumed(.leftMouseDown, 1.17))
        #expect(consumed(.leftMouseDragged, 1.18))
        #expect(consumed(.leftMouseUp, 1.19))
        #expect(!consumed(.leftMouseDown, 1.20))
        #expect(feed(1.24, anchors + [tap]) == close)
        #expect(feed(1.30, []) == nil)
        #expect(consumed(.leftMouseDown, 1.31))
        #expect(consumed(.leftMouseUp, 1.61))

        begin(close)
        #expect(feed(1.18, []) == nil)
        #expect(feed(1.20, [tap]) == nil)
        #expect(!consumed(.leftMouseDown, 1.22))
        begin(close)
        _ = feed(1.18, [anchors[0], TouchPoint(id: 4, x: 0.41, y: 0.51)])
        #expect(!consumed(.leftMouseDown, 1.20))
        begin(close)
        #expect(!consumed(.leftMouseDown, 1.50))
        begin(close)
        #expect(consumed(.leftMouseDown, 1.095))
        #expect(consumed(.leftMouseUp, 1.17))
        begin(close)
        #expect(feed(1.28, anchors + [TouchPoint(id: 0, x: 0.3, y: 0.52)]) == close)
        #expect(feed(1.29, anchors + [tap]) == nil)
        #expect(feed(1.34, anchors) == nil)
        #expect(consumed(.leftMouseDown, 1.35))
        #expect(consumed(.leftMouseUp, 1.36))
        begin(close)
        #expect(!consumed(.leftMouseDown, 1.161, subtype: 0))
        #expect(consumed(.leftMouseDown, 1.162, subtype: 0, hardware: true))
        #expect(consumed(.leftMouseUp, 1.162, subtype: 0, hardware: true))
        #expect(!consumed(.leftMouseDown, 1.17, subtype: 0, hardware: true))
        begin(close)
        #expect(!consumed(.leftMouseDown, 1.23, subtype: 0, hardware: true))
        begin(close)
        #expect(consumed(.leftMouseDown, 1.20, subtype: 0, hardware: true))
        #expect(consumed(.leftMouseUp, 1.21, subtype: 0, hardware: true))
        #expect(feed(1.28, anchors + [tap]) == close)
        #expect(consumed(.leftMouseDown, 1.333, subtype: 0, hardware: true))
        #expect(consumed(.leftMouseUp, 1.406, subtype: 0, hardware: true))
        #expect(feed(1.416, anchors) == nil)
        #expect(!consumed(.leftMouseDown, 1.42, subtype: 0, hardware: true))
        begin(.commandLeftClick)
        #expect(!consumed(.leftMouseDown, 1.17))
    }

    @Test @MainActor func currentProfileActionIsReturnedAfterProfileRefresh() {
        let action = GestureAction.keyboardShortcut([.command, .keyR])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Test", appBundleID: "com.test.app",
                gesture: .tipTapRight, action: action)
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        _ = service.matchedRule(for: TouchFrame(time: 0, touches: []), frontmostBundleID: "com.test.app")
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.01,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50)
                ]), frontmostBundleID: "com.test.app")
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.08,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50),
                    .init(id: 2, x: 0.62, y: 0.50),
                ]), frontmostBundleID: "com.test.app")
        let match = service.matchedRule(
            for: TouchFrame(
                time: 0.14,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50)
                ]), frontmostBundleID: "com.test.app")

        #expect(match?.rule.action == action)
    }

    @Test @MainActor func heliumTipTapProfileReturnsConfiguredActionOnceAfterRealisticFrames() {
        let rightAction = GestureAction.keyboardShortcut([.control, .tab])
        let leftAction = GestureAction.keyboardShortcut([.control, .shift, .tab])
        let twoFingerAction = GestureAction.keyboardShortcut([.command, .keyT])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Helium", appBundleID: "net.imput.helium",
                gesture: .tipTapRight, action: rightAction),
            GestureRule(
                appName: "Helium", appBundleID: "net.imput.helium",
                gesture: .tipTapLeft, action: leftAction),
            GestureRule(
                appName: "Helium", appBundleID: "net.imput.helium",
                gesture: .tipTapRightTwoFinger, action: twoFingerAction),
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        let app = "net.imput.helium"
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]), frontmostBundleID: app, deviceID: 11)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.06,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]), frontmostBundleID: app, deviceID: 11)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.12,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86),
                    .init(id: 2, x: 0.60, y: 0.54, pressure: 0.70),
                ]), frontmostBundleID: app, deviceID: 11)
        let right = service.matchedRule(
            for: TouchFrame(
                time: 0.18,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]), frontmostBundleID: app, deviceID: 11)
        let repeated = service.matchedRule(
            for: TouchFrame(
                time: 0.20,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]), frontmostBundleID: app, deviceID: 11)

        #expect(right?.rule.action == rightAction)
        #expect(repeated == nil)

        _ = service.matchedRule(for: TouchFrame(time: 0.24, touches: []), frontmostBundleID: app, deviceID: 11)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.30,
                touches: [
                    .init(id: 3, x: 0.60, y: 0.39, pressure: 0.30)
                ]), frontmostBundleID: app, deviceID: 11)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.36,
                touches: [
                    .init(id: 3, x: 0.60, y: 0.39, pressure: 0.30),
                    .init(id: 4, x: 0.47, y: 0.54, pressure: 0.20),
                ]), frontmostBundleID: app, deviceID: 11)
        let left = service.matchedRule(
            for: TouchFrame(
                time: 0.42,
                touches: [
                    .init(id: 3, x: 0.60, y: 0.39, pressure: 0.30)
                ]), frontmostBundleID: app, deviceID: 11)

        #expect(left?.rule.action == leftAction)
    }

    @Test @MainActor func matchesTheRuleForTheCurrentTouchDevice() {
        let trackpadAction = GestureAction.keyboardShortcut([.command, .keyT])
        let mouseAction = GestureAction.keyboardShortcut([.command, .keyW])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .twoFingerTap, action: trackpadAction,
                touchDevice: .trackpad),
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .twoFingerTap, action: mouseAction,
                touchDevice: .magicMouse),
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        let touches = [
            TouchPoint(id: 1, x: 0.40, y: 0.50),
            TouchPoint(id: 2, x: 0.60, y: 0.50),
        ]
        _ = service.matchedRule(
            for: TouchFrame(time: 0.01, device: .trackpad, touches: touches),
            frontmostBundleID: "com.test.app", deviceID: 1)
        let trackpadMatch = service.matchedRule(
            for: TouchFrame(time: 0.08, device: .trackpad, touches: []),
            frontmostBundleID: "com.test.app", deviceID: 1)
        #expect(trackpadMatch?.rule.action == trackpadAction)

        MultitouchGestureService.updateProfile(profile)
        _ = service.matchedRule(
            for: TouchFrame(time: 0.20, device: .magicMouse, touches: touches),
            frontmostBundleID: "com.test.app", deviceID: 2)
        let mouseMatch = service.matchedRule(
            for: TouchFrame(time: 0.28, device: .magicMouse, touches: []),
            frontmostBundleID: "com.test.app", deviceID: 2)
        #expect(mouseMatch?.rule.action == mouseAction)
    }

    @Test @MainActor func appSwitchDiscardsTheCurrentTouchSession() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "A", appBundleID: "com.test.a",
                gesture: .tipTapRight, action: .keyboardShortcut([.command, .keyA])),
            GestureRule(
                appName: "B", appBundleID: "com.test.b",
                gesture: .tipTapRight, action: .keyboardShortcut([.command, .keyB])),
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)
        let anchor = TouchFrame(time: 0.01, touches: [.init(id: 1, x: 0.45, y: 0.50)])
        _ = service.matchedRule(for: TouchFrame(time: 0, touches: []), frontmostBundleID: "com.test.a")
        _ = service.matchedRule(for: anchor, frontmostBundleID: "com.test.a")

        #expect(
            service.matchedRule(
                for: TouchFrame(
                    time: 0.08,
                    touches: [
                        .init(id: 1, x: 0.45, y: 0.50),
                        .init(id: 2, x: 0.62, y: 0.50),
                    ]), frontmostBundleID: "com.test.b") == nil)
        #expect(service.matchedRule(for: anchor, frontmostBundleID: "com.test.b") == nil)
        #expect(service.matchedRule(for: TouchFrame(time: 0.20, touches: []), frontmostBundleID: "com.test.b") == nil)

        _ = service.matchedRule(for: anchor, frontmostBundleID: "com.test.b")
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.28,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50),
                    .init(id: 2, x: 0.62, y: 0.50),
                ]), frontmostBundleID: "com.test.b")
        let match = service.matchedRule(
            for: TouchFrame(
                time: 0.34,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50)
                ]), frontmostBundleID: "com.test.b")
        #expect(match?.rule.appBundleID == "com.test.b")
    }

    @Test @MainActor func emptyFrameFromAnotherDeviceDoesNotEndTheActiveSession() {
        let action = GestureAction.keyboardShortcut([.command, .keyR])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Test", appBundleID: "com.test.app",
                gesture: .tipTapRight, action: action)
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)
        _ = service.matchedRule(
            for: TouchFrame(time: 0, touches: []),
            frontmostBundleID: "com.test.app", deviceID: 1)
        let anchor = TouchFrame(time: 0.01, touches: [.init(id: 1, x: 0.45, y: 0.50)])
        _ = service.matchedRule(for: anchor, frontmostBundleID: "com.test.app", deviceID: 1)
        _ = service.matchedRule(
            for: TouchFrame(time: 0.04, device: .magicMouse, touches: []),
            frontmostBundleID: "com.test.app", deviceID: 2)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.08,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50),
                    .init(id: 2, x: 0.62, y: 0.50),
                ]), frontmostBundleID: "com.test.app", deviceID: 1)
        let match = service.matchedRule(
            for: TouchFrame(
                time: 0.14,
                touches: [
                    .init(id: 1, x: 0.45, y: 0.50)
                ]), frontmostBundleID: "com.test.app", deviceID: 1)

        #expect(match?.rule.action == action)
    }

    @Test @MainActor func emptyFrameFromAnotherDeviceWithoutIDsDoesNotEndTheActiveSession() {
        let action = GestureAction.keyboardShortcut([.command, .keyR])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Test", appBundleID: "com.test.app",
                gesture: .twoFingerTap, action: action)
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)
        let touches = [
            TouchPoint(id: 1, x: 0.40, y: 0.50),
            TouchPoint(id: 2, x: 0.60, y: 0.50),
        ]

        _ = service.matchedRule(
            for: TouchFrame(time: 0.01, device: .trackpad, touches: touches),
            frontmostBundleID: "com.test.app")
        #expect(
            service.matchedRule(
                for: TouchFrame(time: 0.04, device: .magicMouse, touches: []),
                frontmostBundleID: "com.test.app") == nil)
        let match = service.matchedRule(
            for: TouchFrame(time: 0.08, device: .trackpad, touches: []),
            frontmostBundleID: "com.test.app")

        #expect(match?.rule.action == action)
    }

    @Test @MainActor func anotherAppsTipSwipeDoesNotDisableImmediateTipTap() {
        let action = GestureAction.keyboardShortcut([.command, .keyR])
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "A", appBundleID: "com.test.a",
                gesture: .tipTapRightTwoFinger, action: action),
            GestureRule(
                appName: "B", appBundleID: "com.test.b",
                gesture: .tipSwipeLeftFingerRight, action: action),
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)
        _ = service.matchedRule(for: TouchFrame(time: 0, touches: []), frontmostBundleID: "com.test.a")
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.01,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                ]), frontmostBundleID: "com.test.a")
        let match = service.matchedRule(
            for: TouchFrame(
                time: 0.08,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                    .init(id: 3, x: 0.66, y: 0.51),
                ]), frontmostBundleID: "com.test.a")

        #expect(match?.gesture == .tipTapRightTwoFinger)
    }

    @Test @MainActor func appliesLongTouchDurationToMatchingFingerCountOnly() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .twoFingerLongTouch,
                action: .keyboardShortcut([.command, .keyT]),
                configuration: .init(longTouchDuration: 0.20))
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        let twoFingerTouches = [
            TouchPoint(id: 1, x: 0.45, y: 0.50),
            TouchPoint(id: 2, x: 0.55, y: 0.50),
        ]
        _ = service.matchedRule(
            for: TouchFrame(time: 0, touches: twoFingerTouches),
            frontmostBundleID: "com.test.app")
        let twoFingerMatch = service.matchedRule(
            for: TouchFrame(time: 0.25, touches: twoFingerTouches),
            frontmostBundleID: "com.test.app")
        #expect(twoFingerMatch?.gesture == .twoFingerLongTouch)

        MultitouchGestureService.updateProfile(profile)
        let oneFingerTouch = [TouchPoint(id: 3, x: 0.50, y: 0.50)]
        _ = service.matchedRule(
            for: TouchFrame(time: 1.00, touches: oneFingerTouch),
            frontmostBundleID: "com.test.app")
        let earlyOneFingerMatch = service.matchedRule(
            for: TouchFrame(time: 1.25, touches: oneFingerTouch),
            frontmostBundleID: "com.test.app")
        #expect(earlyOneFingerMatch == nil)
    }

    @Test @MainActor func returnsTipTapForDistinctSessionsWithNewFingerIDs() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Global", appBundleID: "BT.G",
                gesture: .tipTapRightTwoFinger,
                action: .keyboardShortcut([.command, .keyT]))
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                ]), frontmostBundleID: "com.test.app")
        let first = service.matchedRule(
            for: TouchFrame(
                time: 0.08,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                    .init(id: 3, x: 0.66, y: 0.51),
                ]), frontmostBundleID: "com.test.app")
        _ = service.matchedRule(for: TouchFrame(time: 0.14, touches: []), frontmostBundleID: "com.test.app")

        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.20,
                touches: [
                    .init(id: 4, x: 0.43, y: 0.49),
                    .init(id: 5, x: 0.59, y: 0.50),
                ]), frontmostBundleID: "com.test.app")
        let second = service.matchedRule(
            for: TouchFrame(
                time: 0.26,
                touches: [
                    .init(id: 4, x: 0.43, y: 0.49),
                    .init(id: 5, x: 0.59, y: 0.50),
                    .init(id: 6, x: 0.69, y: 0.51),
                ]), frontmostBundleID: "com.test.app")

        #expect(first?.gesture == .tipTapRightTwoFinger)
        #expect(second?.gesture == .tipTapRightTwoFinger)
    }

    @Test @MainActor func returnsRapidTipTapsWithHeldPressedAnchor() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "Test", appBundleID: "com.test.app",
                gesture: .tipTapRight, action: .keyboardShortcut([.control, .tab]))
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)

        let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50, pressure: 0.65)
        var observed = [GestureKind?]()
        func feed(_ frame: TouchFrame) {
            observed.append(
                service.matchedRule(
                    for: frame, frontmostBundleID: "com.test.app", deviceID: 11)?.gesture)
        }
        feed(TouchFrame(time: 0, touches: [anchor]))
        for cycle in 0..<5 {
            let down = 0.008 + Double(cycle) * 0.072
            let tapped = TouchPoint(id: cycle + 2, x: 0.55, y: 0.76, pressure: 0.65)
            for sample in 0..<6 {
                feed(TouchFrame(time: down + Double(sample) * 0.008, touches: [anchor, tapped]))
            }
            feed(TouchFrame(time: down + 0.056, touches: [anchor]))
        }

        var expected = [GestureKind?](repeating: nil, count: 36)
        expected[7] = .tipTapRight
        expected[10] = .tipTapRight
        expected[17] = .tipTapRight
        expected[24] = .tipTapRight
        expected[31] = .tipTapRight
        #expect(observed == expected)
        _ = service.matchedRule(
            for: TouchFrame(time: 0.36, touches: []), frontmostBundleID: "com.test.app", deviceID: 11)
    }

    @Test @MainActor func earlyFixedTipTapIsLimitedToSafeTabNavigationActions() {
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        let bundle = "com.test.app"

        func run(profile: GestureProfile, tapX: Double) -> [Double] {
            MultitouchGestureService.updateProfile(profile)
            let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50)
            let tapped = TouchPoint(id: 2, x: tapX, y: 0.76)
            let secondTapped = TouchPoint(id: 3, x: tapX, y: 0.76)
            let frames = [
                TouchFrame(time: 0.00, touches: [anchor]),
                TouchFrame(time: 0.008, touches: [anchor, tapped]),
                TouchFrame(time: 0.032, touches: [anchor]),
                TouchFrame(time: 0.080, touches: [anchor, secondTapped]),
                TouchFrame(time: 0.088, touches: [anchor, secondTapped]),
                TouchFrame(time: 0.096, touches: [anchor, secondTapped]),
                TouchFrame(time: 0.104, touches: [anchor]),
            ]
            var times = [Double]()
            for frame in frames {
                if let match = service.matchedRule(for: frame, frontmostBundleID: bundle, deviceID: 11),
                    match.gesture == (tapX > anchor.x ? .tipTapRight : .tipTapLeft)
                {
                    times.append(frame.time)
                }
            }
            _ = service.matchedRule(
                for: TouchFrame(time: 0.12, touches: []), frontmostBundleID: bundle, deviceID: 11)
            return times
        }

        let safe = GestureProfile(rules: [
            .init(
                appName: "Test", appBundleID: bundle, gesture: .tipTapRight,
                action: .keyboardShortcut([.control, .tab])),
            .init(
                appName: "Test", appBundleID: bundle, gesture: .tipTapLeft,
                action: .keyboardShortcut([.control, .shift, .tab])),
        ])
        let unsafe = GestureProfile(rules: [
            .init(
                appName: "Test", appBundleID: bundle, gesture: .tipTapRight,
                action: .keyboardShortcut([.command, .keyR]))
        ])
        let withSwipe = GestureProfile(rules: [
            .init(
                appName: "Test", appBundleID: bundle, gesture: .tipTapRight,
                action: .keyboardShortcut([.control, .tab])),
            .init(
                appName: "Test", appBundleID: bundle, gesture: .tipSwipeLeftFingerRight,
                action: .keyboardShortcut([.command, .rightArrow])),
        ])

        let right = run(profile: safe, tapX: 0.55)
        let left = run(profile: safe, tapX: 0.15)
        let nonNavigation = run(profile: unsafe, tapX: 0.55)
        let competingSwipe = run(profile: withSwipe, tapX: 0.55)
        #expect(right.map { Int(($0 * 1_000).rounded()) } == [32, 96])
        #expect(left.map { Int(($0 * 1_000).rounded()) } == [32, 96])
        #expect(nonNavigation.map { Int(($0 * 1_000).rounded()) } == [32, 104])
        #expect(competingSwipe.map { Int(($0 * 1_000).rounded()) } == [32, 104])
    }

    @Test func acceptsOnlyUnambiguousVerticalTrackpadScrollEvidence() {
        let previous = TouchFrame(
            time: 1.00, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.40),
                .init(id: 2, x: 0.60, y: 0.40),
            ])
        let current = TouchFrame(
            time: 1.03, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.48),
                .init(id: 2, x: 0.60, y: 0.48),
            ])

        let evidence = MultitouchGestureService.scrollEvidence(
            from: previous, to: current, frontmostBundleID: "com.test.app", sessionID: 4)

        #expect(evidence?.device == .trackpad)
        #expect(abs((evidence?.deltaY ?? 0) - 0.08) < 0.000_001)
        #expect(evidence?.bundleID == "com.test.app")
        #expect(evidence?.sessionID == 4)
    }

    @Test func rejectsAmbiguousOrStaleScrollEvidence() {
        let previous = TouchFrame(
            time: 1.00, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.40),
                .init(id: 2, x: 0.60, y: 0.40),
            ])
        let horizontal = TouchFrame(
            time: 1.03, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.48, y: 0.40),
                .init(id: 2, x: 0.68, y: 0.40),
            ])
        let opposite = TouchFrame(
            time: 1.03, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.48),
                .init(id: 2, x: 0.60, y: 0.32),
            ])
        let stale = TouchFrame(
            time: 1.20, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.48),
                .init(id: 2, x: 0.60, y: 0.48),
            ])

        #expect(
            MultitouchGestureService.scrollEvidence(
                from: previous, to: horizontal, frontmostBundleID: "com.test.app", sessionID: 1) == nil)
        #expect(
            MultitouchGestureService.scrollEvidence(
                from: previous, to: opposite, frontmostBundleID: "com.test.app", sessionID: 1) == nil)
        #expect(
            MultitouchGestureService.scrollEvidence(
                from: previous, to: stale, frontmostBundleID: "com.test.app", sessionID: 1) == nil)

        let still = TouchFrame(time: 1.03, device: .trackpad, touches: previous.touches)
        let movedAfterPause = TouchFrame(
            time: 1.06, device: .trackpad,
            touches: [
                .init(id: 1, x: 0.40, y: 0.48),
                .init(id: 2, x: 0.60, y: 0.48),
            ])
        #expect(
            MultitouchGestureService.scrollEvidence(
                from: still, to: movedAfterPause, frontmostBundleID: "com.test.app", sessionID: 1) != nil)
    }

    @Test @MainActor func nilFrontmostAtSessionStartCannotSwitchIntoAnAppRule() {
        let profile = GestureProfile(rules: [
            GestureRule(
                appName: "A", appBundleID: "com.test.a",
                gesture: .tipTapRightTwoFinger,
                action: .keyboardShortcut([.command, .keyR]))
        ])
        let service = MultitouchGestureService.shared
        let previousProfile = currentGestureProfile
        defer { MultitouchGestureService.updateProfile(previousProfile) }
        MultitouchGestureService.updateProfile(profile)
        _ = service.matchedRule(
            for: TouchFrame(
                time: 0.01,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                ]), frontmostBundleID: nil)
        let match = service.matchedRule(
            for: TouchFrame(
                time: 0.08,
                touches: [
                    .init(id: 1, x: 0.42, y: 0.48),
                    .init(id: 2, x: 0.58, y: 0.50),
                    .init(id: 3, x: 0.66, y: 0.51),
                ]), frontmostBundleID: "com.test.a")

        #expect(match == nil)
    }

    @Test func classifiesKnownMultitouchDeviceFamilies() {
        #expect(MultitouchDeviceClassifier.kind(familyID: 112, isBuiltIn: false) == .magicMouse)
        #expect(MultitouchDeviceClassifier.kind(familyID: 98, isBuiltIn: true) == .trackpad)
        #expect(MultitouchDeviceClassifier.kind(familyID: 128, isBuiltIn: false) == .trackpad)
        #expect(MultitouchDeviceClassifier.kind(familyID: 130, isBuiltIn: false) == .trackpad)
    }

    @Test func treatsUnknownMultitouchFamiliesAsTrackpadFallback() {
        #expect(MultitouchDeviceClassifier.kind(familyID: 150, isBuiltIn: false) == .trackpad)
        #expect(MultitouchDeviceClassifier.kind(familyID: nil, isBuiltIn: false) == .trackpad)
    }

    @Test func usesListedMultitouchDevicesWithoutAddingDefaultDuplicate() {
        let listed = [UnsafeMutableRawPointer(bitPattern: 0x1)!]
        let fallback = UnsafeMutableRawPointer(bitPattern: 0x2)!

        #expect(MultitouchGestureService.selectedDevices(listed: listed, fallback: fallback) == listed)
    }

    @Test func fallsBackToDefaultMultitouchDeviceWhenListIsEmpty() {
        let fallback = UnsafeMutableRawPointer(bitPattern: 0x2)!

        #expect(MultitouchGestureService.selectedDevices(listed: [], fallback: fallback) == [fallback])
    }

    @Test func multitouchClockPreservesFrameCadenceAndResyncsAfterSleep() {
        var clock = MultitouchClock()
        let first = clock.align(hardwareTime: 910_000.000, uptime: 857_000.000)
        // 小さなスレッド遅延があってもハードウェアの 8ms 間隔をそのまま保つ
        let second = clock.align(hardwareTime: 910_000.008, uptime: 857_000.014)
        #expect(abs(first - 857_000.000) < 0.0001)
        #expect(abs((second - first) - 0.008) < 0.0001)

        // スリープ復帰などでハードウェア時計が大きく先行したら systemUptime へ再同期する
        let afterSleep = clock.align(hardwareTime: 913_600.000, uptime: 857_001.000)
        #expect(abs(afterSleep - 857_001.000) < 0.0001)
    }

    @Test func cgEventSecondsConvertsMachAbsoluteTicksToUptimeSeconds() throws {
        let event = try #require(CGEvent(mouseEventSource: nil, mouseType: .leftMouseDown,
                                         mouseCursorPosition: .zero, mouseButton: .left))
        let nowUptime = ProcessInfo.processInfo.systemUptime
        event.timestamp = mach_absolute_time()
        #expect(abs(event.seconds - nowUptime) < 0.05)

        event.timestamp = CGEvent.timestamp(forSeconds: 123.456)
        #expect(abs(event.seconds - 123.456) < 0.0001)
    }

}
