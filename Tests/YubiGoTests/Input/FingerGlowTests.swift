import AppKit
import Testing
@testable import YubiGoCore

@Suite struct FingerTrackerTests {
    private typealias Touch = (id: Int, x: Double, y: Double)

    /// 8ms ごとのフレームとして流す
    private func tracker(_ frames: [[Touch]]) -> FingerTracker {
        var tracker = FingerTracker()
        for (index, touches) in frames.enumerated() {
            tracker.follow(TouchFrame(time: Double(index) * 0.008,
                                      touches: touches.map { TouchPoint(id: $0.id, x: $0.x, y: $0.y) }))
        }
        return tracker
    }

    /// 実際のトラックパッドの記録。指の番号 2 と 4 が、途中で別の指に入れ替わる
    private let swipeRight: [[Touch]] = [
        [(4, 0.222, 0.257), (2, 0.364, 0.794), (3, 0.236, 0.568), (1, 0.544, 0.853)],
        [(4, 0.230, 0.264), (2, 0.372, 0.797), (3, 0.249, 0.570), (1, 0.558, 0.858)],
        [(2, 0.236, 0.266), (4, 0.378, 0.798), (3, 0.257, 0.569), (5, 0.564, 0.859)],
        [(2, 0.242, 0.268), (4, 0.388, 0.797), (3, 0.268, 0.566), (5, 0.573, 0.858)],
        [(2, 0.250, 0.271), (4, 0.408, 0.794), (3, 0.281, 0.562), (5, 0.583, 0.855)],
        [(2, 0.262, 0.275), (4, 0.431, 0.787), (3, 0.308, 0.554), (5, 0.595, 0.851)],
        [(2, 0.275, 0.278), (4, 0.458, 0.778), (3, 0.332, 0.542), (5, 0.613, 0.843)],
        [(2, 0.290, 0.282), (4, 0.486, 0.767), (3, 0.349, 0.535), (5, 0.640, 0.831)],
        [(2, 0.305, 0.285), (4, 0.515, 0.755), (3, 0.373, 0.523), (0, 0.640, 0.831)],
        [(0, 0.305, 0.285), (2, 0.531, 0.747), (3, 0.386, 0.516)],
    ]

    @Test func followsEachFingerEvenWhenTheTrackpadSwapsTheirNumbers() throws {
        let fingers = tracker(swipeRight).fingers(for: .threeFingerClickSwipeRight)
        #expect(fingers.count == 4)
        for finger in fingers {
            let first = try #require(finger.path.first), last = try #require(finger.path.last)
            #expect(last.x - first.x > 0.06 && abs(last.y - first.y) < 0.06)
            // 別の指へ飛び移っていない
            #expect(zip(finger.path, finger.path.dropFirst()).allSatisfy { $0.distance(to: $1) < 0.06 })
        }
    }

    @Test func followsFastSwipesOfFingersCloseTogether() throws {
        // 指の間隔 0.12 に対して、1フレームで最大 0.1 進む。番号は毎フレーム入れ替える
        var x = 0.1, frames: [[Touch]] = []
        for (index, step) in [0, 0.02, 0.04, 0.06, 0.08, 0.1, 0.1, 0.1].enumerated() {
            x += step
            frames.append((0..<3).map { (($0 + index) % 3, x + Double($0) * 0.12, 0.5) })
        }
        let fingers = tracker(frames).fingers(for: .threeFingerSwipeRight)
        #expect(fingers.count == 3)
        for finger in fingers {
            #expect(abs(try #require(finger.path.last).x - finger.path[0].x - 0.5) < 0.001)
        }
    }

    @Test func clicksNeverLeaveATrailButTipSwipesShowTheHeldFinger() {
        let drift = (0...12).map { [(1, 0.3 + Double($0) * 0.01, 0.5), (2, 0.6, 0.5)] as [Touch] }
        #expect(tracker(drift).fingers(for: .twoFingerClick).allSatisfy { $0.path.count == 1 && !$0.rests })
        let tipSwipe = tracker(drift).fingers(for: .tipSwipeLeftFingerRight)
        #expect(tipSwipe.map(\.rests) == [false, true] && tipSwipe[0].path.count > 1)
    }

    @Test func theLastFingerToLandIsTheOneTapped() {
        let held = Array(repeating: [(1, 0.5, 0.3)] as [Touch], count: 5)
        let fingers = tracker(held + Array(repeating: [(1, 0.5, 0.3), (2, 0.49, 0.7)], count: 4)).fingers(for: .tipTapRight)
        #expect(fingers.map(\.rests) == [false, true])
    }

    @Test func swipeKeepsItsPathButTapsIgnoreWobble() throws {
        let swipe = tracker((0...20).map { [(1, 0.3 + Double($0) * 0.01, 0.6), (2, 0.35 + Double($0) * 0.01, 0.4)] })
            .fingers(for: .twoFingerSwipeRight)
        #expect(swipe.count == 2)
        for finger in swipe {
            let first = try #require(finger.path.first), last = try #require(finger.path.last)
            #expect(last.x - first.x > 0.17 && last.y == first.y && !finger.rests)
        }
        let tap = tracker((0...4).map { [(1, 0.5 + Double($0) * 0.008, 0.5)] } + [[]]).fingers(for: .oneFingerTap)
        #expect(tap == [GlowFinger(path: [CGPoint(x: 0.5, y: 0.5)])])
    }

    @Test func movementBeforeAllFingersLandIsNotPartOfTheGesture() {
        let pointing = (0...20).map { [(1, 0.2 + Double($0) * 0.01, 0.5)] as [Touch] }
        let fingers = tracker(pointing + Array(repeating: [(1, 0.4, 0.5), (2, 0.6, 0.5)], count: 5)).fingers(for: .twoFingerTap)
        #expect(fingers.map(\.path.count) == [1, 1])
        #expect(abs(fingers[0].path[0].x - 0.4) < 0.021)
    }

    @Test func treatsTemporaryIDAndShortDropoutAsTheSameFinger() {
        let frames: [[Touch]] = [[(0, 0.5, 0.5)], [(7, 0.51, 0.5)], [], [(7, 0.51, 0.5)], []]
        #expect(tracker(Array(frames.prefix(2))).fingers(for: .oneFingerTap).count == 1)
        #expect(tracker(frames).fingers(for: .oneFingerTap).count == 1)
    }

    @Test func countsTheSameFingersAsTheRecognizer() {
        var palm = TouchPoint(id: 1, x: 0.1, y: 0.1), landing = TouchPoint(id: 0, x: 0.2, y: 0.2)
        palm.isPalm = true
        // 触れる直前の指も、認識器は1本と数えて反応する
        landing.isContact = false
        var tracker = FingerTracker()
        tracker.follow(TouchFrame(time: 0, touches: [palm, landing, TouchPoint(id: 3, x: 0.5, y: 0.5)]))
        #expect(tracker.fingers(for: .twoFingerTap).map(\.path) == [[CGPoint(x: 0.2, y: 0.2)], [CGPoint(x: 0.5, y: 0.5)]])
        #expect(FingerTracker().fingers(for: .oneFingerTap).isEmpty)
    }
}

@Suite struct GlowLayoutTests {
    private let screen = CGRect(x: -1440, y: 100, width: 1440, height: 900)
    private let taps = [GlowFinger(path: [CGPoint(x: 0.4, y: 0.45)], rests: true), GlowFinger(path: [CGPoint(x: 0.6, y: 0.55)])]

    private func layout(_ fingers: [GlowFinger], _ gesture: GestureKind = .tipTapRight, cursor: CGPoint) -> GlowLayout {
        GlowLayout(fingers: fingers, gesture: gesture, device: .trackpad, cursor: cursor, screen: screen)
    }

    /// 指の位置をスクリーン座標に戻す
    private func points(_ layout: GlowLayout) -> [CGPoint] {
        layout.fingers.flatMap(\.path).map {
            CGPoint(x: $0.x + layout.origin.x + GlowLayout.canvas.width / 2,
                    y: $0.y + layout.origin.y + GlowLayout.canvas.height / 2)
        }
    }

    @Test func lightsSitJustAboveTheCursorWithoutCoveringIt() throws {
        let cursor = CGPoint(x: -700, y: 500), points = points(layout(taps, cursor: cursor))
        let lowest = try #require(points.map(\.y).min())
        #expect((9...16).contains(lowest - cursor.y))
        #expect(abs((points[0].x + points[1].x) / 2 - cursor.x) <= 1)
    }

    @Test func everyTipTapShowsTheRecognizedSideWhereverTheFingersAre() {
        let expected: [(GestureKind, [Bool])] = [
            (.tipTapLeft, [false, true]), (.tipTapRight, [true, false]),
            (.tipTapLeftTwoFinger, [false, true, true]), (.tipTapMiddle, [true, false, true]),
            (.tipTapRightTwoFinger, [true, true, false]),
            (.tipTapLeftThreeFinger, [false, true, true, true]), (.tipTapRightThreeFinger, [true, true, true, false]),
            (.tipTapLeftFourFinger, [false, true, true, true, true]), (.tipTapRightFourFinger, [true, true, true, true, false]),
        ]
        // 縦に並んだ指、滑ったように見える指、記録がない場合でも、認識した操作のとおりに描く
        let steep = [GlowFinger(path: [CGPoint(x: 0.42, y: 0.70)]), GlowFinger(path: [CGPoint(x: 0.43, y: 0.44), CGPoint(x: 0.42, y: 0.70)])]
        for (gesture, rests) in expected {
            for fingers in [taps, steep, []] {
                let row = layout(fingers, gesture, cursor: CGPoint(x: -700, y: 500)).fingers
                #expect(row.map(\.rests) == rests, "\(gesture)")
                #expect(row.allSatisfy { $0.path.count == 1 })
                #expect(zip(row, row.dropFirst()).allSatisfy { $1.path[0].x - $0.path[0].x >= 24 })
            }
        }
        #expect(GestureKind.allCases.filter(MultitouchGestureService.isTipTap).count == expected.count)
    }

    @Test func tipTapFollowsTheRealSpacingAndTilt() {
        func step(_ held: CGPoint, _ tap: CGPoint, _ gesture: GestureKind = .tipTapRight) -> CGVector {
            let row = layout([GlowFinger(path: [held], rests: true), GlowFinger(path: [tap])], gesture,
                             cursor: CGPoint(x: -700, y: 500)).fingers.map(\.path[0])
            return CGVector(dx: row[1].x - row[0].x, dy: row[1].y - row[0].y)
        }
        let near = step(CGPoint(x: 0.4, y: 0.5), CGPoint(x: 0.55, y: 0.5)), far = step(CGPoint(x: 0.3, y: 0.5), CGPoint(x: 0.6, y: 0.5))
        #expect(far.dx > near.dx * 1.8 && near.dy == 0)
        #expect(step(CGPoint(x: 0.4, y: 0.5), CGPoint(x: 0.6, y: 0.6)).dy > 5)
        #expect(step(CGPoint(x: 0.4, y: 0.5), CGPoint(x: 0.6, y: 0.4)).dy < -5)
        // 真上を叩いて「右」や「左」と認識されたときも、叩いた指は上側のまま左右が読める
        #expect(step(CGPoint(x: 0.41, y: 0.4), CGPoint(x: 0.4, y: 0.7)).dy > 10)
        #expect(step(CGPoint(x: 0.4, y: 0.4), CGPoint(x: 0.41, y: 0.7), .tipTapLeft).dy < -10)
    }

    @Test func widestTipTapStillFitsTheCanvas() {
        for y in [0.0, 1] {
            let hand = (0..<5).map { GlowFinger(path: [CGPoint(x: Double($0) / 4, y: $0 == 4 ? 1 - y : y)], rests: $0 < 4) }
            let points = layout(hand, .tipTapRightFourFinger, cursor: CGPoint(x: -700, y: 500)).fingers.map(\.path[0])
            #expect(points.allSatisfy { abs($0.x) <= 81 && abs($0.y) <= 60 })
        }
    }

    @Test func staysOnTheCursorsScreenAtEveryCorner() {
        for cursor in [CGPoint(x: -1440, y: 100), CGPoint(x: -1, y: 100), CGPoint(x: -1440, y: 999), CGPoint(x: -1, y: 999)] {
            #expect(points(layout(taps, cursor: cursor)).allSatisfy(screen.contains))
        }
        // 上端では、矢印に重ならないよう下に出す
        #expect(points(layout(taps, cursor: CGPoint(x: -700, y: 999))).allSatisfy { $0.y < 999 - 24 })
    }

    @Test func shortSwipesAreLongEnoughToReadAndKeepTheirDirection() {
        let swipe = GlowFinger(path: [CGPoint(x: 0.4, y: 0.7), CGPoint(x: 0.4, y: 0.58)])
        let path = layout([swipe], .oneFingerSwipeDown, cursor: CGPoint(x: -700, y: 500)).fingers[0].path
        #expect(path[0].x == path[1].x)
        #expect(path[0].y - path[1].y > 31)
    }

    @Test func pinchedFingersNeverCrossWhenStretched() {
        let pinch = [GlowFinger(path: [CGPoint(x: 0.4, y: 0.5), CGPoint(x: 0.47, y: 0.5)]),
                     GlowFinger(path: [CGPoint(x: 0.6, y: 0.5), CGPoint(x: 0.53, y: 0.5)])]
        let fingers = layout(pinch, .twoFingerPinchIn, cursor: CGPoint(x: -700, y: 500)).fingers
        #expect(fingers[0].path[1].x < fingers[1].path[1].x)
        #expect(fingers[1].path[0].x - fingers[0].path[0].x > 60)
    }

    @Test func drawsThePadOnlyWhenThePlaceMatters() throws {
        let corner = layout([GlowFinger(path: [CGPoint(x: 1, y: 0)])], .cornerClickBottomRight, cursor: CGPoint(x: -700, y: 500))
        let pad = try #require(corner.pad), point = corner.fingers[0].path[0]
        #expect(point.x > 0 && point.x < pad.width / 2 && point.y < 0 && point.y > -pad.height / 2)
        for gesture in [GestureKind.tipTapRight, .threeFingerTap, .fourFingerSwipeDown, .twoFingerDoubleTap] {
            #expect(layout(taps, gesture, cursor: .zero).pad == nil)
        }
    }
}

@Suite @MainActor struct FingerGlowViewTests {
    private func motion(_ gesture: GestureKind = .tipTapRight, _ fingers: [GlowFinger]? = nil, doubled: Bool = false,
                        reduceMotion: Bool = false) -> GlowMotion {
        var motion = GlowMotion()
        motion.start(layout(gesture, fingers), doubled: doubled, reduceMotion: reduceMotion, shift: .zero)
        return motion
    }

    private func layout(_ gesture: GestureKind, _ fingers: [GlowFinger]? = nil) -> GlowLayout {
        GlowLayout(fingers: fingers ?? [GlowFinger(path: [CGPoint(x: 0.4, y: 0.5)], rests: true),
                                        GlowFinger(path: [CGPoint(x: 0.6, y: 0.5)])],
                   gesture: gesture, device: .trackpad, cursor: CGPoint(x: 400, y: 400),
                   screen: CGRect(x: 0, y: 0, width: 1000, height: 800))
    }

    private func run(_ motion: inout GlowMotion, _ seconds: Double) {
        for _ in 0..<Int((seconds * 120).rounded()) { motion.step(1.0 / 120) }
    }

    @Test func lightsAppearImmediatelyAndAlwaysGoOut() {
        for gesture in [GestureKind.tipTapRight, .twoFingerDoubleTap, .cornerClickBottomRight] {
            var motion = motion(gesture, doubled: gesture == .twoFingerDoubleTap)
            run(&motion, 0.05)
            #expect(motion.lights[1].alpha > 0.8)
            run(&motion, 1.4)
            #expect(!motion.isVisible)
        }
    }

    @Test func anotherTapContinuesFromTheCurrentLight() {
        var motion = motion()
        run(&motion, 0.2)
        let before = motion.lights[1]
        // カーソルが10pt動いて表示面もずれた場合
        motion.start(layout(.tipTapRight), doubled: false, reduceMotion: false, shift: CGVector(dx: -10, dy: 0))
        motion.step(0.0001)
        #expect(abs(motion.lights[1].alpha - before.alpha) < 0.02)
        #expect(abs(motion.lights[1].position.x - (before.position.x - 10)) < 0.5)
        run(&motion, 0.25)
        #expect(abs(motion.lights[1].position.x - before.position.x) < 0.1)
    }

    @Test func everyTapInAQuickRunCanBeCounted() {
        var motion = motion()
        for _ in 0..<4 {
            motion.start(layout(.tipTapRight), doubled: false, reduceMotion: false, shift: .zero)
            motion.step(1.0 / 120)
            #expect(motion.lights[1].press < 0.1)
            run(&motion, 0.14)
            #expect(motion.lights[1].press > 0.6)
        }
        var double = self.motion(.twoFingerDoubleTap, doubled: true), presses: [Double] = []
        for _ in 0..<48 { double.step(1.0 / 120); presses.append(double.lights[1].press) }
        #expect(zip(presses, presses.dropFirst()).filter { $0 > 0.5 && $1 < 0.1 }.count == 1)
    }

    @Test func reduceMotionShowsTheResultWithoutTravelOrRipple() {
        let swipe = [GlowFinger(path: [CGPoint(x: 0.3, y: 0.5), CGPoint(x: 0.7, y: 0.5)])]
        var motion = motion(.oneFingerSwipeRight, swipe, reduceMotion: true)
        motion.step(1.0 / 120)
        let start = motion.lights[0].position
        run(&motion, 0.3)
        #expect(motion.lights[0].position == start && motion.lights[0].ripple == 0)
        #expect(motion.isVisible)
    }

    @Test func tapGlowsInTheChosenColorBesideAGrayRestingFinger() throws {
        for color in FingerGlowColor.allCases {
            let view = FingerGlowView(frame: CGRect(origin: .zero, size: GlowLayout.canvas))
            let layout = layout(.tipTapRight)
            view.play(layout, color: color, doubled: false, reduceMotion: false, shift: .zero)
            for _ in 0..<18 { view.advance(by: 1.0 / 120) }
            let rest = try brightest(view, near: layout.fingers[0].path[0]), tap = try brightest(view, near: layout.fingers[1].path[0])
            #expect(chroma(rest) < 0.2)
            #expect(chroma(tap) > 0.4, "\(color)")
            for _ in 0..<150 { view.advance(by: 1.0 / 120) }
            #expect(try brightest(view, near: layout.fingers[1].path[0]).alphaComponent == 0)
        }
    }

    @Test func panelNeverTakesClicksOrFocus() {
        _ = NSApplication.shared
        let panel = FingerGlow.makePanel()
        #expect(panel.ignoresMouseEvents && !panel.canBecomeKey && !panel.hidesOnDeactivate)
        #expect(panel.styleMask.contains(.nonactivatingPanel))
        #expect(!panel.isOpaque && !panel.hasShadow)
        #expect(panel.level.rawValue > NSWindow.Level.popUpMenu.rawValue)
        #expect(panel.collectionBehavior.contains([.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary]))
    }

    /// 見本を光らせて、そのパネルと表示面を返す
    private func lit(_ glow: FingerGlow) throws -> (panel: NSPanel, view: FingerGlowView) {
        _ = NSApplication.shared
        glow.preview()
        let panel = try #require(glow.panel)
        return (panel, try #require(panel.contentView as? FingerGlowView))
    }

    @Test func aLitPanelContinuesAndIsReleasedOnceTheLightGoesOut() throws {
        let glow = FingerGlow()
        defer { glow.isEnabled = false }
        let first = try lit(glow)
        #expect(try lit(glow).panel === first.panel)
        for _ in 0..<240 where glow.panel != nil { first.view.advance(by: 1.0 / 120) }
        #expect(glow.panel == nil && !first.panel.isVisible && first.view.link == nil)
        #expect(try lit(glow).panel !== first.panel)
    }

    @Test func turningGesturesOffStopsTheLightAtOnce() throws {
        let glow = FingerGlow()
        let first = try lit(glow)
        glow.isEnabled = false
        #expect(glow.panel == nil && !first.panel.isVisible && first.view.link == nil)
        glow.preview()
        #expect(glow.panel == nil)
    }

    @Test func aPanelThatIsNoLongerShowingIsStoppedAndReplaced() throws {
        let glow = FingerGlow()
        defer { glow.isEnabled = false }
        let first = try lit(glow)
        first.panel.orderOut(nil)
        #expect(try lit(glow).panel !== first.panel)
        #expect(first.view.link == nil)
    }

    private func brightest(_ view: NSView, near point: CGPoint) throws -> NSColor {
        let size = GlowLayout.canvas
        let rep = try #require(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(size.width) * 2, pixelsHigh: Int(size.height) * 2, bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        rep.size = size
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        view.draw(view.bounds)
        let x = Int((point.x + size.width / 2) * 2), y = Int((size.height / 2 - point.y) * 2)
        let colors = (-4...4).flatMap { dx in (-4...4).compactMap { dy in rep.colorAt(x: x + dx, y: y + dy) } }
        return try #require(colors.max { $0.alphaComponent < $1.alphaComponent })
    }

    private func chroma(_ color: NSColor) -> Double {
        let parts = [color.redComponent, color.greenComponent, color.blueComponent]
        return parts.max()! - parts.min()!
    }
}
