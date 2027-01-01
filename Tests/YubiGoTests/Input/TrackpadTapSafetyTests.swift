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

    @Test func typingDuringAnyPhaseBlocksSingleTapAndTipTap() {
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
            #expect(recognizer.update(frame) != .tipTapRight)
        }
    }

    private static let tipTaps: [GestureKind] = [.tipTapLeft, .tipTapRight, .tipTapLeftTwoFinger, .tipTapRightTwoFinger]

    private func anchorCount(_ gesture: GestureKind) -> Int {
        gesture == .tipTapLeft || gesture == .tipTapRight ? 1 : 2
    }

    private func anchorFrame(_ gesture: GestureKind, at time: Double) -> TouchFrame {
        fingers(anchorCount(gesture), 0.5, at: time)
    }

    /// 固定した指に、左右どちらかの追加の指を足したフレーム。
    private func tappedFrame(_ gesture: GestureKind, at time: Double, state: UInt32 = 4) -> TouchFrame {
        var frame = anchorFrame(gesture, at: time)
        let left = gesture == .tipTapLeft || gesture == .tipTapLeftTwoFinger
        frame.touches.append(contact(id: 9, x: left ? 0.15 : 0.75, state: state))
        return frame
    }

    private func contact(id: Int, x: Double, y: Double = 0.5, pressure: Double = 0.2, state: UInt32) -> TouchPoint {
        var point = TouchPoint(id: id, x: x, y: y, pressure: pressure)
        point.applyTrackpadContact(state: state, majorAxis: 3, minorAxis: 3)
        return point
    }

    /// 指を固定したまま2回タップし、最後に全指を離す。
    private func doubleTipTap(_ gesture: GestureKind, at time: Double) -> [TouchFrame] {
        [anchorFrame(gesture, at: time), tappedFrame(gesture, at: time + 0.1), anchorFrame(gesture, at: time + 0.16),
         tappedFrame(gesture, at: time + 0.26), anchorFrame(gesture, at: time + 0.32), fingers(0, 0, at: time + 0.4)]
    }

    private func block(_ frame: inout TouchFrame, byPalm: Bool) {
        if byPalm {
            frame.touches[frame.touches.count - 1].applyTrackpadContact(state: 4, majorAxis: 15, minorAxis: 15)
        } else {
            frame.typingActive = true
        }
    }

    private func recognizedTipTaps(_ frames: [TouchFrame], with recognizer: inout GestureRecognizer) -> [GestureKind] {
        let kinds = Self.tipTaps + [.tipTapMiddle, .tipTapLeftThreeFinger, .tipTapRightThreeFinger]
        return frames.compactMap { recognizer.update($0) }.filter(kinds.contains)
    }

    @Test(arguments: tipTaps, [false, true])
    func typingOrPalmInOneFrameBlocksTipTapUntilLift(gesture: GestureKind, byPalm: Bool) {
        for phase in 0...2 {
            var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
            var frames = doubleTipTap(gesture, at: 0)
            block(&frames[phase], byPalm: byPalm)
            // 2本固定は追加の指が触れた時点で確定するため、離す瞬間の入力で止まるのは2回目から。
            let confirmedBeforeBlock = phase == 2 && anchorCount(gesture) == 2
            #expect(recognizedTipTaps(frames, with: &recognizer) == (confirmedBeforeBlock ? [gesture] : []))
            #expect(recognizedTipTaps(doubleTipTap(gesture, at: 1), with: &recognizer) == [gesture, gesture])
        }
    }

    @Test(arguments: tipTaps, [false, true])
    func typingOrPalmDoesNotHoldClickForTipTap(gesture: GestureKind, byPalm: Bool) {
        for phase in [nil, 0, 1] {
            var recognizer = GestureRecognizer()
            var frames = Array(doubleTipTap(gesture, at: 0).prefix(2))
            if let phase { block(&frames[phase], byPalm: byPalm) }
            for frame in frames { _ = recognizer.update(frame) }
            #expect(recognizer.tipTapCandidate?.gesture == (phase == nil ? gesture : nil))
        }
    }

    @Test(arguments: tipTaps)
    func tipTapStartsWhenAddedFingerMakesContact(gesture: GestureKind) {
        for (hoverSamples, contacts) in [(3, false), (1, true), (3, true), (60, true)] {
            var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
            _ = recognizer.update(anchorFrame(gesture, at: 0))
            let states = Array(repeating: UInt32(2), count: hoverSamples) + (contacts ? [3, 4, 4] : [])
            var results: [GestureKind] = []
            for (index, state) in states.enumerated() {
                results += recognizedTipTaps([tappedFrame(gesture, at: 0.1 + Double(index) * 0.008, state: state)], with: &recognizer)
                if state == 2 {
                    #expect(results.isEmpty)
                    #expect(recognizer.tipTapCandidate == nil)
                }
            }
            let end = 0.1 + Double(states.count) * 0.008
            results += recognizedTipTaps([anchorFrame(gesture, at: end), fingers(0, 0, at: end + 0.05)], with: &recognizer)
            #expect(results == (contacts ? [gesture] : []))
        }
    }

    @Test(arguments: [GestureKind.tipTapLeftTwoFinger, .tipTapRightTwoFinger])
    func liftedAnchorRepeatWaitsForContact(gesture: GestureKind) {
        for contacts in [false, true] {
            var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
            let first = [anchorFrame(gesture, at: 0), tappedFrame(gesture, at: 0.1), fingers(0, 0, at: 0.16)]
            #expect(recognizedTipTaps(first, with: &recognizer) == [gesture])
            let states: [UInt32] = [2, 2] + (contacts ? [3, 4] : [])
            var frames = states.enumerated().map { tappedFrame(gesture, at: 0.2 + Double($0.offset) * 0.008, state: $0.element) }
            frames += [anchorFrame(gesture, at: 0.24), fingers(0, 0, at: 0.28)]
            #expect(recognizedTipTaps(frames, with: &recognizer) == (contacts ? [gesture] : []))
        }
    }

    @Test func simultaneousLandingIgnoresFingerThatNeverMakesContact() {
        for contacts in [false, true] {
            var recognizer = GestureRecognizer()
            let frames = [tappedFrame(.tipTapRight, at: 0, state: 2), tappedFrame(.tipTapRight, at: 0.008, state: contacts ? 4 : 2),
                          anchorFrame(.tipTapRight, at: 0.1), fingers(0, 0, at: 0.15)]
            #expect(recognizedTipTaps(frames, with: &recognizer) == (contacts ? [.tipTapRight] : []))
        }
    }

    @Test func hoverDuringStaggeredLandingKeepsSwipeAndThreeFingerAnchor() {
        let xs = [0.65, 0.55, 0.45, 0.35]
        func frame(_ time: Double, _ states: [UInt32], y: Double = 0.3) -> TouchFrame {
            TouchFrame(time: time, touches: states.enumerated().map { contact(id: $0.offset, x: xs[$0.offset], y: y, state: $0.element) })
        }
        // 3本目が非接触のまま遅れて接触しても、着地途中の指をタブ操作にしない。
        var swipe = GestureRecognizer(configuration: heliumProfile.recognitionConfiguration)
        let landing = [frame(0, [4, 4]), frame(0.016, [4, 4, 2]), frame(0.032, [4, 4, 2]), frame(0.048, [4, 4, 4]), frame(0.052, [4, 4, 4, 4])]
        #expect(recognizedTipTaps(landing, with: &swipe).isEmpty)
        #expect(swipe.update(frame(0.12, [4, 4, 4, 4], y: 0.6)) == .fourFingerSwipeDown)

        // 非接触の着地が重なっても、3本固定の土台は保つ。
        var anchored = GestureRecognizer(configuration: heliumProfile.recognitionConfiguration)
        let anchors = [frame(0, [2]), frame(0.008, [2, 2]), frame(0.016, [2, 2, 2]), frame(0.024, [4, 4, 4]), frame(0.4, [4, 4, 4])]
        #expect(recognizedTipTaps(anchors, with: &anchored).isEmpty)
        #expect(recognizedTipTaps([frame(0.5, [4, 4, 4, 2]), frame(0.508, [4, 4, 4, 4])], with: &anchored) == [.tipTapLeftThreeFinger])
    }

    private func row(_ time: Double, _ points: [(id: Int, x: Double, state: UInt32)], pressure: Double = 0.2) -> TouchFrame {
        TouchFrame(time: time, touches: points.map { contact(id: $0.id, x: $0.x, pressure: $0.id == 9 ? 0.1 : pressure, state: $0.state) })
    }

    @Test func longHoverDoesNotTurnPressedAnchorsIntoClick() {
        for (gesture, anchors) in [(GestureKind.tipTapLeft, [(1, 0.5, UInt32(4))]),
                                   (.tipTapLeftTwoFinger, [(1, 0.5, 4), (2, 0.6, 4)])] {
            var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
            _ = recognizer.update(row(0, anchors, pressure: 0.6))
            for index in 0...37 {
                #expect(recognizer.update(row(0.1 + Double(index) * 0.01, anchors + [(9, 0.3, 2)], pressure: 0.6)) == nil)
            }
            let tap = [row(0.5, anchors + [(9, 0.3, 4)], pressure: 0.6), row(0.56, anchors, pressure: 0.6), fingers(0, 0, at: 0.6)]
            #expect(recognizedTipTaps(tap, with: &recognizer) == [gesture])
        }
    }

    @Test func movingAnchorIsFollowedWhileAddedFingerHovers() {
        func results(_ frames: [TouchFrame]) -> [GestureKind] {
            var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
            return recognizedTipTaps(frames, with: &recognizer)
        }
        // 固定した2本が追加の指へ寄っても、左右を取り違えない。
        #expect(results([row(0, [(1, 0.5, 4), (2, 0.6, 4)]), row(0.1, [(1, 0.5, 4), (2, 0.6, 4), (9, 0.42, 2)]),
                         row(0.2, [(1, 0.58, 4), (2, 0.68, 4), (9, 0.45, 2)]),
                         row(0.3, [(1, 0.58, 4), (2, 0.68, 4), (9, 0.45, 4)])]) == [.tipTapLeftTwoFinger])

        // 1本ずつ着地した2本固定も、大きく動いて静止した位置を土台にする。
        #expect(results([row(0, [(1, 0.4, 4)]), row(0.1, [(1, 0.4, 4), (2, 0.5, 4)])]
            + (0...8).map { row(0.2 + Double($0) * 0.05, [(1, 0.4 + Double($0) * 0.04, 4), (2, 0.5 + Double($0) * 0.04, 4), (9, 0.55, 2)]) }
            + [row(0.7, [(1, 0.72, 4), (2, 0.82, 4), (9, 0.55, 4)]), row(0.76, [(1, 0.72, 4), (2, 0.82, 4)])]) == [.tipTapLeftTwoFinger])

        let moving = [row(0, [(1, 0.3, 4)])] + (0...10).map { row(0.1 + Double($0) * 0.04, [(1, 0.3 + Double($0) * 0.03, 4), (9, 0.33, 2)]) }
            + [row(0.55, [(1, 0.6, 4), (9, 0.33, 4)])]
        #expect(results(moving + [row(0.6, [(9, 0.33, 4)]), fingers(0, 0, at: 0.65)]).isEmpty)
        #expect(results(moving + [row(0.6, [(1, 0.6, 4)]), fingers(0, 0, at: 0.65)]) == [.tipTapLeft])
    }

    @Test func laterFingerContactingFirstDoesNotBecomeAnchor() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        let frames = [row(0, [(1, 0.4, 2)]), row(0.008, [(1, 0.4, 2), (9, 0.6, 2)]), row(0.016, [(1, 0.4, 2), (9, 0.6, 4)]),
                      row(0.024, [(1, 0.4, 4), (9, 0.6, 4)]), row(0.08, [(9, 0.6, 4)]), fingers(0, 0, at: 0.1)]
        #expect(recognizedTipTaps(frames, with: &recognizer).isEmpty)
    }

    @Test func vanishedHoverDoesNotChangeFollowingRelease() {
        for (state, expected) in [(UInt32(4), [GestureKind.tipTapRight]), (2, [])] {
            for hover in [false, true] {
                var recognizer = GestureRecognizer()
                let pair = [(id: 1, x: 0.4, state: UInt32(4)), (2, 0.6, state)]
                let frames = [row(0, pair), row(0.05, pair + (hover ? [(9, 0.2, 2)] : [])), row(0.058, pair),
                              row(0.066, [(1, 0.4, 4)]), fingers(0, 0, at: 0.1)]
                #expect(recognizedTipTaps(frames, with: &recognizer) == expected)
            }
        }
    }

    @Test func twoFingerFixedTipSwipeRequiresContact() {
        let anchors = [(id: 1, x: 0.5, state: UInt32(4)), (2, 0.6, 4)]
        for contacts in [false, true] {
            var recognizer = GestureRecognizer(configuration: .init(enabledTipTapGestures: [.tipTapLeftTwoFinger],
                enabledGestures: [.tipSwipeLeftFingerLeft, .tipTapLeftTwoFinger]))
            _ = recognizer.update(row(0, anchors))
            for index in 0...40 {
                #expect(recognizer.update(row(0.1 + Double(index) * 0.01, anchors + [(9, 0.3, 2)])) == nil)
            }
            let state: UInt32 = contacts ? 4 : 2
            #expect(recognizer.update(row(0.6, anchors + [(9, 0.3, state)])) == nil)
            #expect(recognizer.update(row(0.7, anchors + [(9, 0.17, state)])) == (contacts ? .tipSwipeLeftFingerLeft : nil))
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

    /// Rex と同じく、1本固定の TipTap だけを設定したアプリ。
    private func oneFingerTipTapRecognizer(adding gestures: [GestureKind] = []) -> GestureRecognizer {
        recognizer(for: [.tipTapLeft, .tipTapRight] + gestures)
    }

    private func recognizer(for gestures: [GestureKind]) -> GestureRecognizer {
        let rules = gestures.map {
            GestureRule(appName: "Rex", appBundleID: "com.superlogical.rex", gesture: $0,
                        action: .keyboardShortcut($0 == .tipTapLeft ? [.control, .shift, .tab] : [.control, .tab]))
        }
        return GestureRecognizer(configuration: GestureProfile(rules: rules).recognitionConfiguration)
    }

    /// 8ms 周期で、固定指（ID 1）と追加の指を指定した時間だけ流し、最後に全指を離す。
    private func contactFrames(_ phases: [(milliseconds: Int, tapID: Int?)], from start: Double = 0,
                               pressure: Double) -> [TouchFrame] {
        let contacts = phases.flatMap { phase in
            let tap = phase.tapID.map { [TouchPoint(id: $0, x: 0.6, y: 0.5, pressure: pressure)] } ?? []
            return Array(repeating: [TouchPoint(id: 1, x: 0.4, y: 0.5, pressure: pressure)] + tap, count: phase.milliseconds / 8)
        }
        return (contacts + [[]]).enumerated().map { TouchFrame(time: start + Double($0.offset) * 0.008, touches: $0.element) }
    }

    @Test(arguments: [0.3, 0.6], [56, 80])
    func remainingFingerBecomesAnchorAfterSimultaneousLanding(pressure: Double, gap: Int) {
        var recognizer = oneFingerTipTapRecognizer()
        // 同時に置いた1回目は選ばず、1本残して足した2回目だけを認める。
        let frames = contactFrames([(56, 2), (gap, nil), (56, 3), (80, nil)], pressure: pressure)
        #expect(recognizedTipTaps(frames, with: &recognizer) == [.tipTapRight])
    }

    @Test(arguments: [0.3, 0.6])
    func remainingFingerBecomesAnchorAfterSlowTap(pressure: Double) {
        var recognizer = oneFingerTipTapRecognizer()
        let frames = contactFrames([(80, nil), (400, 2), (80, nil), (56, 3), (80, nil)], pressure: pressure)
        #expect(recognizedTipTaps(frames, with: &recognizer) == [.tipTapRight])
    }

    @Test(arguments: [8, 24, 40])
    func bounceAfterTwoFingerContactIsNotATipTap(gap: Int) {
        var recognizer = oneFingerTipTapRecognizer()
        let frames = contactFrames([(600, 2), (gap, nil), (16, 3), (16, nil)], pressure: 0.3)
        #expect(recognizedTipTaps(frames, with: &recognizer).isEmpty)
    }

    @Test func typingBlocksRemainingFingerUntilLift() {
        var recognizer = oneFingerTipTapRecognizer()
        let phases: [(milliseconds: Int, tapID: Int?)] = [(56, 2), (80, nil), (56, 3), (80, nil)]
        var frames = contactFrames(phases, pressure: 0.3)
        frames[0].typingActive = true
        #expect(recognizedTipTaps(frames, with: &recognizer).isEmpty)
        #expect(recognizedTipTaps(contactFrames(phases, from: 1, pressure: 0.3), with: &recognizer) == [.tipTapRight])
    }

    @Test(arguments: [0.3, 0.6])
    func liftingRemainingFingerIsNotATapOrClick(pressure: Double) {
        // 再タップが成功した場合と、動いて失敗した場合の両方で、残した指を離す。
        for drift in [0.0, 0.2] {
            var recognizer = oneFingerTipTapRecognizer(adding: [.oneFingerTap, .cornerClickBottomRight])
            var frames = contactFrames([(56, 2), (80, nil), (56, 3), (40, nil)], pressure: pressure)
            for index in frames.indices {
                // 右下で離し、単独の指ならタップやコーナークリックになる条件にする。
                for touch in frames[index].touches.indices {
                    frames[index].touches[touch].x += 0.35
                    frames[index].touches[touch].y = 0.9
                }
                frames[index].trackpadButtonPressed = index > 24
                if index > 20, frames[index].touches.count == 2 { frames[index].touches[1].y -= drift }
            }
            let gestures = frames.compactMap { recognizer.update($0) }
            #expect(gestures.filter { $0 == .tipTapRight }.count == (drift == 0 ? 1 : 0))
            #expect(!gestures.contains { $0.rawValue.hasPrefix("oneFinger") || $0.rawValue.hasPrefix("cornerClick") })
        }
    }

    @Test func boundTwoFingerClickStillFiresWithOneFingerTipTap() {
        for bound in [true, false] {
            var recognizer = oneFingerTipTapRecognizer(adding: bound ? [.twoFingerClick] : [])
            let gestures = contactFrames([(56, 2)], pressure: 0.6).compactMap { recognizer.update($0) }
            // 両指が同じ強さのクリックは、matchingRule が twoFingerClick のルールへ対応づける。
            #expect(gestures.filter { $0 == .twoFingerClickBothFingersSame }.count == (bound ? 1 : 0))
        }
    }

    @Test func boundTwoFingerClickKeepsSessionUntilLift() {
        var recognizer = oneFingerTipTapRecognizer(adding: [.twoFingerClick])
        let frames = contactFrames([(56, 2), (80, nil), (56, 3), (80, nil)], pressure: 0.6)
        let gestures = frames.compactMap { recognizer.update($0) }
        #expect(!gestures.contains(.tipTapRight))
        #expect(gestures.last == .releaseLastFingerAfterTwoFingers)
    }

    @Test(arguments: [[], [GestureKind.tipTapLeftTwoFinger]])
    func remainingFingerKeepsTwoFingerGestureWithoutOneFingerTipTap(tipTaps: [GestureKind]) {
        // 1本固定の TipTap がなければ数え直さず、握り直した2本指の操作を残す。
        var recognizer = recognizer(for: [.twoFingerLongTouch] + tipTaps)
        let frames = contactFrames([(56, 2), (64, nil), (800, 3)], pressure: 0.3)
        #expect(frames.compactMap { recognizer.update($0) }.contains(.twoFingerLongTouch))
    }
}
