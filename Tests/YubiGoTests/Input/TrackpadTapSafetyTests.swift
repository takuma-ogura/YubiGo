import CoreGraphics
import Testing
@testable import YubiGoCore

@Suite struct TrackpadTapSafetyTests {
    @Test func rejectsNoiseWithoutSeedingDoubleTap() {
        let contact = TouchPoint(id: 1, x: 0.84, y: 0.15, pressure: 0.2)
        for (samples, duration, pressure) in [(1, 0.1, 0.2), (2, 0.008, 0.2), (2, 0.016, 0.2), (2, 0.1, 0.0)] {
            var recognizer = GestureRecognizer()
            var point = contact
            point.pressure = pressure
            for index in 0..<samples {
                _ = recognizer.update(TouchFrame(time: Double(index) * duration / 2, touches: [point]))
            }
            #expect(recognizer.update(TouchFrame(time: duration, touches: [])) == nil)
            for time in [0.15, 0.18] {
                _ = recognizer.update(TouchFrame(time: time, touches: [contact]))
            }
            #expect(recognizer.update(TouchFrame(time: 0.22, touches: [])) == .oneFingerTapUpperRight)
        }
    }

    private func fingers(_ count: Int, _ y: Double, at time: Double, offset: Int = 0) -> TouchFrame {
        let points = (0..<count).map { i in
            TouchPoint(id: i + offset, x: 0.35 + Double(i) * 0.1, y: y, pressure: 0.2)
        }
        return TouchFrame(time: time, touches: points)
    }

    @Test func requiresContinuousContactsForFourFingerSwipe() {
        for replacement in [false, true] {
            var recognizer = GestureRecognizer()
            _ = recognizer.update(fingers(4, 0.3, at: 0))
            if !replacement { _ = recognizer.update(fingers(2, 0.4, at: 0.01)) }
            let result = recognizer.update(fingers(4, 0.6, at: 0.08, offset: replacement ? 1 : 0))
            #expect(result != .fourFingerSwipeDown)
        }
    }

    @Test func recognizesSwipeWhenFingersLandInSequence() {
        for count in [3, 4] {
            var recognizer = GestureRecognizer(configuration: .init(enabledTipTapGestures: [],
                enabledGestures: [.threeFingerSwipeDown, .fourFingerSwipeDown]))
            for n in 1...count {
                _ = recognizer.update(fingers(n, 0.3, at: Double(n) * 0.008))
            }
            let result = recognizer.update(fingers(count, 0.6, at: 0.12))
            #expect(result == (count == 3 ? .threeFingerSwipeDown : .fourFingerSwipeDown))
        }
    }

    @Test func physicalDirectionsAndTapRegions() {
        for (rawY, swipe, tap) in [(0.8, GestureKind.fourFingerSwipeUp, GestureKind.oneFingerTapTop),
                                   (0.2, .fourFingerSwipeDown, .oneFingerTapBottom)] {
            var recognizer = GestureRecognizer()
            _ = recognizer.update(fingers(4, 0.5, at: 0).forGestureRecognition)
            #expect(recognizer.update(fingers(4, rawY, at: 0.1).forGestureRecognition) == swipe)
            _ = recognizer.update(fingers(0, 0, at: 0.2))
            for t in [0.3, 0.33] {
                _ = recognizer.update(fingers(1, rawY, at: t).forGestureRecognition)
            }
            #expect(recognizer.update(fingers(0, 0, at: 0.4)) == tap)
        }
        var mouse = fingers(1, 0.2, at: 0)
        mouse.device = .magicMouse
        #expect(mouse.forGestureRecognition == mouse)
    }

    @Test func ignoresPalmAndHoverWithoutProducingAnEarlyRelease() {
        for (state, axis) in [(UInt32(2), Float(3)), (4, 15)] {
            var recognizer = GestureRecognizer()
            for time in [0.0, 0.03, 0.06] {
                var frame = fingers(1, 0.8, at: time)
                frame.touches[0].applyTrackpadContact(state: state, majorAxis: axis, minorAxis: axis)
                let result = recognizer.update(frame)
                #expect(result == nil || result == .oneFingerTouchStart)
            }
            #expect(recognizer.update(fingers(0, 0, at: 0.08)) == nil)
        }
    }

    @Test func onlyHardwareNonModifierKeysExtendSuppression() {
        var typing = TypingActivity()
        for (type, key, pid, state) in [(CGEventType.flagsChanged, CGKeyCode(55), Int64(0), Int64(1)),
                                        (.keyDown, 56, 0, 1), (.keyDown, 12, 42, 1), (.keyDown, 12, 0, 0)] {
            typing.observe(type: type, keyCode: key, sourcePID: pid, sourceState: state, isRepeat: false, time: 0)
            #expect(!typing.suppressesTap(at: 0.1))
        }
        typing.observe(type: .keyDown, keyCode: 12, sourcePID: 0, sourceState: 1, isRepeat: false, time: 1)
        #expect(typing.suppressesTap(at: 1.5))
        #expect(!typing.suppressesTap(at: 3))
        typing.observe(type: .keyDown, keyCode: 0, sourcePID: 0, sourceState: 1, isRepeat: false, time: 4)
        typing.observe(type: .keyDown, keyCode: 0, sourcePID: 0, sourceState: 1, isRepeat: true, time: 4.5)
        typing.observe(type: .keyUp, keyCode: 0, sourcePID: 0, sourceState: 1, isRepeat: false, time: 5)
        #expect(typing.suppressesTap(at: 5.25))
        #expect(!typing.suppressesTap(at: 5.251))
    }

    @Test func typingDuringAnyPhaseBlocksOnlySingleTap() {
        for phase in [0, 1, 2] {
            var recognizer = GestureRecognizer()
            for i in 0...2 {
                var frame = fingers(i == 2 ? 0 : 1, 0.8, at: Double(i) * 0.05)
                frame.typingActive = i == phase
                let gesture = recognizer.update(frame)
                if i == 2 { #expect(gesture == nil) }
            }
            for time in [0.12, 0.16] { _ = recognizer.update(fingers(1, 0.8, at: time)) }
            #expect(recognizer.update(fingers(0, 0, at: 0.2)) == .oneFingerTapBottom)
        }
        var recognizer = GestureRecognizer()
        for (i, count) in [1, 2, 1, 2, 1].enumerated() {
            var frame = fingers(count, 0.5, at: Double(i) * 0.1)
            frame.typingActive = true
            let result = recognizer.update(frame)
            if i == 2 || i == 4 { #expect(result == .tipTapRight) }
        }
    }

    private var heliumProfile: GestureProfile {
        GestureProfile(rules: [
            GestureRule(appName: "Helium", appBundleID: "net.imput.helium", gesture: .tipTapLeftTwoFinger,
                        action: .keyboardShortcut([.command, .keyW])),
            GestureRule(appName: "Helium", appBundleID: "net.imput.helium", gesture: .tipTapLeftThreeFinger,
                        action: .keyboardShortcut([.shift, .command, .keyW])),
            GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .fourFingerSwipeDown,
                        action: .keyboardShortcut([.command, .keyQ]))
        ])
    }

    @Test func liftedAnchorsRepeatOnlyTheConfirmedSide() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        let anchors = fingers(2, 0.5, at: 0)
        _ = recognizer.update(anchors)
        #expect(recognizer.update(fingers(3, 0.5, at: 0.08)) == .tipTapRightTwoFinger)
        _ = recognizer.update(fingers(0, 0, at: 0.12))
        var next = anchors
        next.time = 0.2
        next.touches.append(.init(id: 3, x: 0.2, y: 0.5, pressure: 0.2))
        #expect(recognizer.update(next) == .threeFingerTouchStart)
    }

    @Test func tabNavigationRequiresAnAnchorAndRejectsShortScrolls() {
        let profile = GestureProfile(rules: [
            .init(appName: "Helium", appBundleID: "net.imput.helium", gesture: .tipTapRight,
                  action: .keyboardShortcut([.control, .tab])),
            .init(appName: "Helium", appBundleID: "net.imput.helium", gesture: .tipTapLeft,
                  action: .keyboardShortcut([.control, .shift, .tab]))
        ])
        for x in [0.25, 0.65] {
            let anchor = TouchPoint(id: 1, x: 0.45, y: 0.5, pressure: 0.6)
            let tap = TouchPoint(id: 2, x: x, y: 0.5, pressure: 0.6)
            func gestures(held: Bool, drift: Double) -> [GestureKind] {
                var recognizer = GestureRecognizer(configuration: profile.recognitionConfiguration)
                let moved = [anchor, tap].map { TouchPoint(id: $0.id, x: $0.x, y: $0.y + drift, pressure: 0.6) }
                let frames = (held ? [TouchFrame(time: 0, touches: [anchor])] : []) + [
                    TouchFrame(time: 0.08, touches: [anchor, tap]),
                    TouchFrame(time: 0.12, touches: moved),
                    TouchFrame(time: 0.14, touches: [moved[0]]),
                    TouchFrame(time: 0.15, touches: [])
                ]
                return frames.compactMap { recognizer.update($0) }.filter { $0 == .tipTapLeft || $0 == .tipTapRight }
            }
            #expect(gestures(held: false, drift: 0).isEmpty)
            #expect(gestures(held: true, drift: 0.025).isEmpty)
            #expect(gestures(held: true, drift: 0.002) == [x < anchor.x ? .tipTapLeft : .tipTapRight])
        }
    }

    @Test func twoFingerScrollOrTouchDoesNotPrimeHeliumCloseTab() {
        for startY in [0.5, 0.7] {
            var recognizer = GestureRecognizer(configuration: heliumProfile.recognitionConfiguration)
            func frame(_ time: Double, count: Int, y: Double) -> TouchFrame {
                let points = [0.65, 0.55, 0.45, 0.35].prefix(count).enumerated().map {
                    TouchPoint(id: $0.offset, x: $0.element, y: y, pressure: 0.2)
                }
                return TouchFrame(time: time, touches: points).forGestureRecognition
            }
            _ = recognizer.update(frame(0, count: 2, y: startY))
            _ = recognizer.update(frame(0.08, count: 2, y: 0.7))
            _ = recognizer.update(frame(0.1, count: 0, y: 0))
            #expect(recognizer.update(frame(0.2, count: 3, y: 0.7)) == .threeFingerTouchStart)
            #expect(recognizer.update(frame(0.208, count: 4, y: 0.7)) == nil)
            #expect(recognizer.update(frame(0.32, count: 4, y: 0.4)) == .fourFingerSwipeDown)
        }
    }

    @Test func heliumStaggeredLandingDoesNotCloseTabOrWindow() {
        for initialCount in [1, 2, 3] {
            var recognizer = GestureRecognizer(configuration: heliumProfile.recognitionConfiguration)
            let points = [0.65, 0.55, 0.45, 0.35].enumerated().map {
                TouchPoint(id: $0.offset, x: $0.element, y: 0.7, pressure: 0.2)
            }
            for n in initialCount...4 {
                let frame = TouchFrame(time: Double(n) * 0.008, touches: Array(points.prefix(n)))
                let result = recognizer.update(frame.forGestureRecognition)
                #expect(result == nil || result == .oneFingerTouchStart || result == .twoFingerTouchStart || result == .threeFingerTouchStart)
            }
            var stationary = recognizer
            for n in (0...3).reversed() {
                let frame = TouchFrame(time: 0.1 - Double(n) * 0.008, touches: Array(points.prefix(n)))
                let result = stationary.update(frame.forGestureRecognition)
                #expect(result != .tipTapLeftTwoFinger && result != .tipTapLeftThreeFinger)
            }
            var moved = TouchFrame(time: 0.12, touches: points)
            for index in moved.touches.indices { moved.touches[index].y = 0.4 }
            #expect(recognizer.update(moved.forGestureRecognition) == .fourFingerSwipeDown)
        }
    }

    @Test func oneMovingFingerAmongFourIsNotASwipe() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(fingers(2, 0.1, at: 0))
        _ = recognizer.update(fingers(4, 0.1, at: 0.01))
        var frame = fingers(4, 0.1, at: 0.12)
        frame.touches[3].y = 0.86
        #expect(recognizer.update(frame) != .fourFingerSwipeDown)
    }

    @Test func typingPalmAndHoverBlockSingleFingerPressureClicks() {
        let cornerStart = TouchPoint(id: 1, x: 0.90, y: 0.90, pressure: 0.10)
        let cornerPress = TouchPoint(id: 1, x: 0.90, y: 0.90, pressure: 0.55)
        let forcePress = TouchPoint(id: 1, x: 0.50, y: 0.50, pressure: 0.86)

        // タイピング中に始まった接触は、後続フレームで typingActive が解除されても離指まで抑止する。
        var typingRecognizer = GestureRecognizer()
        var startFrame = TouchFrame(time: 0.0, touches: [cornerStart])
        startFrame.typingActive = true
        _ = typingRecognizer.update(startFrame)
        let pressFrame = TouchFrame(time: 0.06, touches: [cornerPress])
        #expect(typingRecognizer.update(pressFrame) == nil)
        _ = typingRecognizer.update(TouchFrame(time: 0.10, touches: []))

        // 離指後の通常のクリックは認識される。
        _ = typingRecognizer.update(TouchFrame(time: 0.20, touches: [cornerStart]))
        #expect(typingRecognizer.update(TouchFrame(time: 0.26, touches: [cornerPress])) == .cornerClickBottomRight)

        // パーム接触および非接触状態では cornerClick / forceClick を発火しない。
        for (state, axis) in [(UInt32(2), Float(3)), (4, 15)] {
            for target in [cornerPress, forcePress] {
                var recognizer = GestureRecognizer()
                var start = TouchFrame(time: 0.0, touches: [TouchPoint(id: 1, x: target.x, y: target.y, pressure: 0.10)])
                start.touches[0].applyTrackpadContact(state: state, majorAxis: axis, minorAxis: axis)
                _ = recognizer.update(start)
                var press = TouchFrame(time: 0.06, touches: [target])
                press.touches[0].applyTrackpadContact(state: state, majorAxis: axis, minorAxis: axis)
                #expect(recognizer.update(press) == nil)
            }
        }
    }

    @Test func cornerClickRequiresHardwareButtonWhenTracked() {
        let cornerStart = TouchPoint(id: 1, x: 0.90, y: 0.90, pressure: 0.10)
        let cornerPress = TouchPoint(id: 1, x: 0.90, y: 0.90, pressure: 0.55)

        var unclicked = GestureRecognizer()
        var start = TouchFrame(time: 0.0, touches: [cornerStart])
        start.trackpadButtonPressed = false
        _ = unclicked.update(start)
        var press = TouchFrame(time: 0.06, touches: [cornerPress])
        press.trackpadButtonPressed = false
        #expect(unclicked.update(press) == nil)

        var clicked = GestureRecognizer()
        var clickedStart = TouchFrame(time: 0.0, touches: [cornerStart])
        clickedStart.trackpadButtonPressed = false
        _ = clicked.update(clickedStart)
        var clickedPress = TouchFrame(time: 0.06, touches: [cornerPress])
        clickedPress.trackpadButtonPressed = true
        #expect(clicked.update(clickedPress) == .cornerClickBottomRight)
    }
}
