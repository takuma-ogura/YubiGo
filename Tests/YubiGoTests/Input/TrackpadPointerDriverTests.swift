import CoreGraphics
import Testing
@testable import YubiGoCore

@Suite struct TrackpadPointerDriverTests {
    private let display = [CGRect(x: 0, y: 0, width: 1470, height: 956)]
    private let start = CGPoint(x: 700, y: 500)
    private let pxPerMM = TrackpadPointerDriver.pixelsPerMillimeter

    private func frame(_ driver: inout TrackpadPointerDriver, _ touches: [TrackpadTouch],
                       active: Bool = true, button: Bool = false, factor: Double = 2,
                       cursor: CGPoint? = nil, displays: [CGRect]? = nil) -> CGPoint? {
        driver.warpPoint(touches: touches, pointerActive: active, buttonPressed: button, factor: factor,
                         cursor: cursor ?? start, displays: displays ?? display)
    }

    private func finger(_ x: Double, _ y: Double, id: Int = 1) -> TrackpadTouch {
        TrackpadTouch(id: id, x: x, y: y)
    }

    @Test func movesByFingerDistanceTimesSpeed() {
        var driver = TrackpadPointerDriver()
        #expect(frame(&driver, [finger(50, 30)]) == nil)
        let warp = frame(&driver, [finger(51, 30)])
        #expect(warp == CGPoint(x: 700 + pxPerMM * 2, y: 500))
    }

    @Test func trackpadUpMovesCursorUp() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(50, 30)])
        let warp = frame(&driver, [finger(50, 31)])
        #expect(warp == CGPoint(x: 700, y: 500 - pxPerMM * 2))
    }

    @Test func accumulatesSubPixelMovement() {
        var driver = TrackpadPointerDriver()
        var last: CGPoint?
        for i in 0...100 {
            if let warp = frame(&driver, [finger(50 + Double(i) * 0.01, 30)], factor: 1) { last = warp }
        }
        #expect(last == CGPoint(x: 700 + pxPerMM, y: 500))
    }

    @Test func restartsFromCurrentCursorAfterPointerStops() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(50, 30)])
        _ = frame(&driver, [finger(51, 30)])
        #expect(frame(&driver, [finger(52, 30)], active: false) == nil)
        let moved = CGPoint(x: 100, y: 100)
        _ = frame(&driver, [finger(52, 30)], cursor: moved)
        let warp = frame(&driver, [finger(53, 30)], cursor: moved)
        #expect(warp == CGPoint(x: 100 + pxPerMM * 2, y: 100))
    }

    @Test func ignoresTwoFingerScroll() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(50, 30), finger(60, 30, id: 2)])
        #expect(frame(&driver, [finger(50, 32), finger(60, 32, id: 2)]) == nil)
    }

    @Test func followsMovingFingerWhileClickDragging() {
        var driver = TrackpadPointerDriver()
        let thumb = finger(60, 5, id: 2)
        _ = frame(&driver, [finger(50, 30), thumb], button: true)
        let warp = frame(&driver, [finger(51, 30), thumb], button: true)
        #expect(warp == CGPoint(x: 700 + pxPerMM * 2, y: 500))
    }

    @Test func dragFollowsSecondFingerAfterThumbPressedFirst() {
        var driver = TrackpadPointerDriver()
        let thumb = finger(60, 5, id: 2)
        _ = frame(&driver, [finger(59, 5, id: 2)])
        _ = frame(&driver, [thumb], button: true)
        let cursor = CGPoint(x: 760, y: 500)
        _ = frame(&driver, [thumb, finger(50, 30)], button: true, cursor: cursor)
        let warp = frame(&driver, [finger(59.9, 5, id: 2), finger(51, 30)], button: true, cursor: cursor)
        #expect(warp == CGPoint(x: cursor.x + pxPerMM * 2, y: cursor.y))
    }

    @Test func dragDoesNotWarpBackToOldPositionWhenFingersChange() {
        var driver = TrackpadPointerDriver()
        let thumb = finger(60, 5, id: 2)
        _ = frame(&driver, [finger(50, 30), thumb], button: true)
        _ = frame(&driver, [finger(51, 30), thumb], button: true)
        let cursor = CGPoint(x: 920, y: 500)
        #expect(frame(&driver, [finger(59.9, 5, id: 2)], button: true, cursor: cursor) == nil)
        _ = frame(&driver, [thumb, finger(10, 30, id: 3)], button: true, cursor: cursor)
        let warp = frame(&driver, [finger(11, 30, id: 3), thumb], button: true, cursor: cursor)
        #expect(warp == CGPoint(x: cursor.x + pxPerMM * 2, y: cursor.y))
    }

    @Test func dragIgnoresInvalidFingerJumpBeforeChoosingMovingFinger() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(20, 5), finger(50, 30, id: 2)], button: true)
        let warp = frame(&driver, [finger(90, 5), finger(51, 30, id: 2)], button: true)
        #expect(warp == CGPoint(x: start.x + pxPerMM * 2, y: start.y))
    }

    @Test func slowDragIgnoresOscillatingThumbAndKeepsFineMotion() {
        var driver = TrackpadPointerDriver()
        var cursor = start
        for i in 0...14 {
            let thumb = finger(i.isMultiple(of: 2) ? 60 : 59.9, 5, id: 2)
            let moving = finger(50 + Double(i) * 0.05, 30)
            let warp = frame(&driver, [thumb, moving], button: true, cursor: cursor)
            if i >= 6 { #expect(warp?.x == cursor.x + 3) }
            if let warp {
                #expect(warp.x > cursor.x)
                cursor = warp
            }
        }
        #expect(frame(&driver, [finger(59.9, 5, id: 2), finger(50.7, 30)],
                      button: true, cursor: cursor) == nil)
    }

    @Test func ignoresFingerJump() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(10, 30)])
        #expect(frame(&driver, [finger(90, 30)]) == nil)
    }

    @Test func clampsToDisplayEdge() {
        var driver = TrackpadPointerDriver()
        _ = frame(&driver, [finger(50, 30)], cursor: CGPoint(x: 1460, y: 100))
        let warp = frame(&driver, [finger(52, 30)], cursor: CGPoint(x: 1460, y: 100))
        #expect(warp == CGPoint(x: 1469, y: 100))
    }

    @Test func movesOntoAdjacentDisplay() {
        var driver = TrackpadPointerDriver()
        let displays = display + [CGRect(x: 1470, y: 0, width: 1920, height: 1080)]
        let cursor = CGPoint(x: 1460, y: 100)
        _ = frame(&driver, [finger(50, 30)], cursor: cursor, displays: displays)
        let warp = frame(&driver, [finger(51, 30)], cursor: cursor, displays: displays)
        #expect(warp == CGPoint(x: 1460 + pxPerMM * 2, y: 100))
    }
}
