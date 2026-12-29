import Foundation
import Testing
@testable import YubiGoCore

@Suite struct GestureRecognizerTests {
    @Test func resetDropsPendingGestureState() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(
            TouchFrame(
                time: 0,
                touches: [
                    .init(id: 1, x: 0.40, y: 0.50)
                ]))

        recognizer.reset()

        let result = recognizer.update(TouchFrame(time: 0.10, touches: []))
        #expect(result == nil)
    }

    @Test func immediateTipTapFiresOnceWhileTheTappedFingerRemainsDown() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        let anchor = [
            TouchPoint(id: 1, x: 0.42, y: 0.48),
            TouchPoint(id: 2, x: 0.58, y: 0.50),
        ]
        _ = recognizer.update(TouchFrame(time: 0, touches: anchor))

        let first = recognizer.update(
            TouchFrame(
                time: 0.08,
                touches: anchor + [
                    .init(id: 3, x: 0.66, y: 0.51)
                ]))
        let held = recognizer.update(
            TouchFrame(
                time: 0.20,
                touches: anchor + [
                    .init(id: 3, x: 0.66, y: 0.51)
                ]))
        let released = recognizer.update(TouchFrame(time: 0.30, touches: anchor))
        let second = recognizer.update(
            TouchFrame(
                time: 0.40,
                touches: anchor + [
                    .init(id: 4, x: 0.66, y: 0.51)
                ]))
        let secondReleased = recognizer.update(TouchFrame(time: 0.50, touches: anchor))
        let lifted = recognizer.update(TouchFrame(time: 0.60, touches: []))

        #expect(first == .tipTapRightTwoFinger)
        #expect(held == nil)
        #expect(released == nil)
        #expect(second == .tipTapRightTwoFinger)
        #expect(secondReleased == nil)
        #expect(lifted == nil)
    }

    @Test func swipeEndsWithReleaseInsteadOfATap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(
            TouchFrame(
                time: 0,
                touches: [
                    .init(id: 1, x: 0.70, y: 0.50),
                    .init(id: 2, x: 0.72, y: 0.54),
                    .init(id: 3, x: 0.74, y: 0.46),
                ]))
        let swipe = recognizer.update(
            TouchFrame(
                time: 0.12,
                touches: [
                    .init(id: 1, x: 0.35, y: 0.50),
                    .init(id: 2, x: 0.37, y: 0.54),
                    .init(id: 3, x: 0.39, y: 0.46),
                ]))
        let release = recognizer.update(TouchFrame(time: 0.15, touches: []))

        #expect(swipe == .threeFingerSwipeLeft)
        #expect(release == .releaseLastFingerAfterThreeFingers)
    }

    @Test func shortFingerMovementDoesNotBecomeATap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(
            TouchFrame(
                time: 0,
                touches: [
                    .init(id: 1, x: 0.50, y: 0.50)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.10,
                touches: [
                    .init(id: 1, x: 0.56, y: 0.50)
                ]))

        #expect(recognizer.update(TouchFrame(time: 0.14, touches: [])) == nil)
    }

    @Test func recognizesThreeFingerSwipeLeft() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.70, y: 0.50),
            .init(id: 2, x: 0.72, y: 0.54),
            .init(id: 3, x: 0.74, y: 0.46),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 2, x: 0.37, y: 0.54),
            .init(id: 3, x: 0.39, y: 0.46),
        ]))

        #expect(gesture == .threeFingerSwipeLeft)
    }

    @Test func recognizesThreeFingerSwipeRight() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.30, y: 0.50),
            .init(id: 2, x: 0.32, y: 0.54),
            .init(id: 3, x: 0.34, y: 0.46),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.65, y: 0.50),
            .init(id: 2, x: 0.67, y: 0.54),
            .init(id: 3, x: 0.69, y: 0.46),
        ]))

        #expect(gesture == .threeFingerSwipeRight)
    }

    @Test func recognizesThreeFingerSwipeUpAndDown() {
        var upRecognizer = GestureRecognizer()
        _ = upRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.70),
            .init(id: 2, x: 0.54, y: 0.72),
            .init(id: 3, x: 0.46, y: 0.74),
        ]))
        let up = upRecognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.50, y: 0.35),
            .init(id: 2, x: 0.54, y: 0.37),
            .init(id: 3, x: 0.46, y: 0.39),
        ]))

        var downRecognizer = GestureRecognizer()
        _ = downRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.30),
            .init(id: 2, x: 0.54, y: 0.32),
            .init(id: 3, x: 0.46, y: 0.34),
        ]))
        let down = downRecognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.50, y: 0.65),
            .init(id: 2, x: 0.54, y: 0.67),
            .init(id: 3, x: 0.46, y: 0.69),
        ]))

        #expect(up == .threeFingerSwipeUp)
        #expect(down == .threeFingerSwipeDown)
    }

    @Test func recognizesOneFingerRegionTapOnRelease() {
        var leftRecognizer = GestureRecognizer()
        _ = leftRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.12, y: 0.50, pressure: 0.2),
        ]))
        _ = leftRecognizer.update(TouchFrame(time: 0.05, touches: [
            .init(id: 1, x: 0.12, y: 0.50, pressure: 0.2),
        ]))
        let left = leftRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var upperRightRecognizer = GestureRecognizer()
        _ = upperRightRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.84, y: 0.18, pressure: 0.2),
        ]))
        _ = upperRightRecognizer.update(TouchFrame(time: 0.05, touches: [
            .init(id: 1, x: 0.84, y: 0.18, pressure: 0.2),
        ]))
        let upperRight = upperRightRecognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(left == .oneFingerTapLeftSideMiddle)
        #expect(upperRight == .oneFingerTapUpperRight)
    }

    @Test func recognizesOneFingerTouchTapDoubleTapAndLongTouch() {
        var startRecognizer = GestureRecognizer()
        let start = startRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.50),
        ]))

        var tapRecognizer = GestureRecognizer()
        _ = tapRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.2),
        ]))
        _ = tapRecognizer.update(TouchFrame(time: 0.05, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.2),
        ]))
        let tap = tapRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var doubleRecognizer = GestureRecognizer()
        _ = doubleRecognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.2),
        ]))
        _ = doubleRecognizer.update(TouchFrame(time: 0.05, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.2),
        ]))
        _ = doubleRecognizer.update(TouchFrame(time: 0.10, touches: []))
        _ = doubleRecognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.51, y: 0.50, pressure: 0.2),
        ]))
        _ = doubleRecognizer.update(TouchFrame(time: 0.29, touches: [
            .init(id: 1, x: 0.51, y: 0.50, pressure: 0.2),
        ]))
        let double = doubleRecognizer.update(TouchFrame(time: 0.34, touches: []))

        var longRecognizer = GestureRecognizer()
        _ = longRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.50),
        ]))
        let long = longRecognizer.update(TouchFrame(time: 0.55, touches: [
            .init(id: 1, x: 0.51, y: 0.50),
        ]))

        #expect(start == .oneFingerTouchStart)
        #expect(tap == .oneFingerTap)
        #expect(double == .oneFingerDoubleTap)
        #expect(long == .oneFingerLongTouch)
    }

    @Test func usesTheThresholdForTheCurrentFingerCount() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                longTouchDuration: 0.80,
                longTouchDurations: [2: 0.20]))
        let twoFingerTouches = [
            TouchPoint(id: 1, x: 0.45, y: 0.50),
            TouchPoint(id: 2, x: 0.55, y: 0.50),
        ]
        _ = recognizer.update(TouchFrame(time: 0, touches: twoFingerTouches))
        #expect(recognizer.update(TouchFrame(time: 0.25, touches: twoFingerTouches)) == .twoFingerLongTouch)

        recognizer.reset()
        let oneFingerTouch = [TouchPoint(id: 1, x: 0.50, y: 0.50)]
        _ = recognizer.update(TouchFrame(time: 0, touches: oneFingerTouch))
        #expect(recognizer.update(TouchFrame(time: 0.25, touches: oneFingerTouch)) == nil)
    }

    @Test func recognizesMagicMouseTapRegionsWithoutChangingTrackpadRegions() {
        var leftRecognizer = GestureRecognizer()
        _ = leftRecognizer.update(
            TouchFrame(
                time: 0.0, device: .magicMouse,
                touches: [
                    .init(id: 1, x: 0.18, y: 0.55)
                ]))
        let left = leftRecognizer.update(TouchFrame(time: 0.12, device: .magicMouse, touches: []))

        var rightRecognizer = GestureRecognizer()
        _ = rightRecognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [
            .init(id: 1, x: 0.82, y: 0.55),
        ]))
        let right = rightRecognizer.update(TouchFrame(time: 0.12, device: .magicMouse, touches: []))

        var aboveAppleRecognizer = GestureRecognizer()
        _ = aboveAppleRecognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [
            .init(id: 1, x: 0.50, y: 0.18),
        ]))
        let aboveApple = aboveAppleRecognizer.update(TouchFrame(time: 0.12, device: .magicMouse, touches: []))

        var trackpadRecognizer = GestureRecognizer()
        _ = trackpadRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.18, y: 0.55, pressure: 0.2),
        ]))
        _ = trackpadRecognizer.update(TouchFrame(time: 0.05, touches: [
            .init(id: 1, x: 0.18, y: 0.55, pressure: 0.2),
        ]))
        let trackpad = trackpadRecognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(left == .magicMouseOneFingerTapLeft)
        #expect(right == .magicMouseOneFingerTapRight)
        #expect(aboveApple == .magicMouseOneFingerTapAboveApple)
        #expect(trackpad == .oneFingerTapLeftSideMiddle)
    }

    @Test func recognizesRepeatedMagicMouseOneFingerTapAsRegionTap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [
            .init(id: 1, x: 0.18, y: 0.55),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.12, device: .magicMouse, touches: []))
        _ = recognizer.update(TouchFrame(time: 0.24, device: .magicMouse, touches: [
            .init(id: 1, x: 0.19, y: 0.55),
        ]))
        let second = recognizer.update(TouchFrame(time: 0.34, device: .magicMouse, touches: []))

        #expect(first == .magicMouseOneFingerTapLeft)
        #expect(second == .magicMouseOneFingerTapLeft)
    }

    @Test func recognizesMagicMouseOneFingerMiddleClick() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [
            .init(id: 1, x: 0.50, y: 0.55, pressure: 0.10),
        ]))
        let click = recognizer.update(TouchFrame(time: 0.06, device: .magicMouse, touches: [
            .init(id: 1, x: 0.50, y: 0.55, pressure: 0.55),
        ]))

        #expect(click == .magicMouseOneFingerMiddleClick)
    }

    @Test func recognizesMagicMouseTouchTopSwipeAndScroll() {
        var touchTopRecognizer = GestureRecognizer()
        let oneTop = touchTopRecognizer.update(magicMouseFrame(time: 0.0, count: 1, x: 0.50, y: 0.20))

        var threeTopRecognizer = GestureRecognizer()
        let threeTop = threeTopRecognizer.update(magicMouseFrame(time: 0.0, count: 3, x: 0.50, y: 0.20))

        var swipeRecognizer = GestureRecognizer()
        _ = swipeRecognizer.update(magicMouseFrame(time: 0.0, count: 1, x: 0.30, y: 0.55))
        let swipe = swipeRecognizer.update(magicMouseFrame(time: 0.12, count: 1, x: 0.62, y: 0.55))

        var scrollUpRecognizer = GestureRecognizer()
        let scrollUp = scrollUpRecognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [], scrollDeltaY: 3))

        var scrollDownRecognizer = GestureRecognizer()
        let scrollDown = scrollDownRecognizer.update(TouchFrame(time: 0.0, device: .magicMouse, touches: [], scrollDeltaY: -3))

        #expect(oneTop == .magicMouseOneFingerTouchTop)
        #expect(threeTop == .magicMouseThreeFingerTouchTop)
        #expect(swipe == .oneFingerSwipeRight)
        #expect(scrollUp == .magicMouseScrollUp)
        #expect(scrollDown == .magicMouseScrollDown)
    }

    @Test func recognizesMagicMouseFourAndFiveFingerLongTouch() {
        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(magicMouseFrame(time: 0.0, count: 4, x: 0.50, y: 0.55))
        let four = fourRecognizer.update(magicMouseFrame(time: 0.55, count: 4, x: 0.51, y: 0.55))

        var fiveRecognizer = GestureRecognizer()
        _ = fiveRecognizer.update(magicMouseFrame(time: 0.0, count: 5, x: 0.50, y: 0.55))
        let five = fiveRecognizer.update(magicMouseFrame(time: 0.55, count: 5, x: 0.51, y: 0.55))

        #expect(four == .fourFingerLongTouch)
        #expect(five == .fiveFingerLongTouch)
    }

    @Test func recognizesMagicMouseTwoFingerFixedTipSwipeDirections() {
        var upRecognizer = GestureRecognizer()
        _ = upRecognizer.update(TouchFrame(time: 0.00, device: .magicMouse, touches: [
            .init(id: 2, x: 0.50, y: 0.55),
            .init(id: 3, x: 0.62, y: 0.55),
        ]))
        _ = upRecognizer.update(TouchFrame(time: 0.06, device: .magicMouse, touches: [
            .init(id: 1, x: 0.38, y: 0.55),
            .init(id: 2, x: 0.50, y: 0.55),
            .init(id: 3, x: 0.62, y: 0.55),
        ]))
        let up = upRecognizer.update(TouchFrame(time: 0.18, device: .magicMouse, touches: [
            .init(id: 1, x: 0.38, y: 0.34),
            .init(id: 2, x: 0.50, y: 0.55),
            .init(id: 3, x: 0.62, y: 0.55),
        ]))

        #expect(up == .tipSwipeLeftFingerUp)
    }

    @Test func recognizesTouchBarSwipeDirections() {
        var oneRecognizer = GestureRecognizer()
        _ = oneRecognizer.update(touchBarFrame(time: 0.0, count: 1, x: 0.70))
        let one = oneRecognizer.update(touchBarFrame(time: 0.12, count: 1, x: 0.30))

        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(touchBarFrame(time: 0.0, count: 4, x: 0.30))
        let four = fourRecognizer.update(touchBarFrame(time: 0.12, count: 4, x: 0.70))

        #expect(one == .touchBarOneFingerSwipeLeft)
        #expect(four == .touchBarFourFingerSwipeRight)
    }

    @Test func ignoresVerticalTouchBarMovement() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, device: .touchBar, touches: [
            .init(id: 1, x: 0.50, y: 0.20),
        ]))
        let gesture = recognizer.update(TouchFrame(time: 0.12, device: .touchBar, touches: [
            .init(id: 1, x: 0.52, y: 0.80),
        ]))

        #expect(gesture == nil)
    }

    @Test func recognizesReleaseLastFingerByPreviousTouchCount() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let release = recognizer.update(TouchFrame(time: 0.30, touches: []))

        #expect(release == .releaseLastFingerAfterThreeFingers)
    }

    @Test func recognizesOneFingerCircleDirections() {
        var clockwise = GestureRecognizer()
        let clockwiseFrames = circleFrames(clockwise: true)
        var clockwiseGesture: GestureKind?
        for frame in clockwiseFrames {
            clockwiseGesture = clockwise.update(frame)
        }

        var counterClockwise = GestureRecognizer()
        let counterFrames = circleFrames(clockwise: false)
        var counterGesture: GestureKind?
        for frame in counterFrames {
            counterGesture = counterClockwise.update(frame)
        }

        #expect(clockwiseGesture == .oneFingerCircleClockwise)
        #expect(counterGesture == .oneFingerCircleCounterClockwise)
    }

    @Test func retriggersCircleOnEachAdditionalFullCircle() {
        var recognizer = GestureRecognizer(configuration: .init(circleCompletion: 0.9))
        let gestures = circleFrames(clockwise: true, loops: 2.1).compactMap { recognizer.update($0) }

        #expect(gestures.filter { $0 == .oneFingerCircleClockwise }.count == 2)
    }

    @Test func rejectsSlowSingleCircleWhenCompletionIsAtMostOne() {
        var recognizer = GestureRecognizer(configuration: .init(circleCompletion: 0.9))
        var circle: GestureKind?
        for frame in circleFrames(clockwise: true, loops: 1.0, step: 0.5) {
            let gesture = recognizer.update(frame)
            if gesture == .oneFingerCircleClockwise || gesture == .oneFingerCircleCounterClockwise {
                circle = gesture
            }
        }

        #expect(circle == nil)
    }

    @Test func usesConfiguredLongTouchDurationAndCircleCompletion() {
        var longRecognizer = GestureRecognizer(configuration: .init(longTouchDuration: 0.80))
        _ = longRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.50),
        ]))
        let tooEarly = longRecognizer.update(TouchFrame(time: 0.55, touches: [
            .init(id: 1, x: 0.51, y: 0.50),
        ]))
        let long = longRecognizer.update(TouchFrame(time: 0.82, touches: [
            .init(id: 1, x: 0.51, y: 0.50),
        ]))

        var circleRecognizer = GestureRecognizer(configuration: .init(circleCompletion: 1.2))
        var oneCircle: GestureKind?
        for frame in circleFrames(clockwise: true, loops: 1.0) {
            if circleRecognizer.update(frame) == .oneFingerCircleClockwise { oneCircle = .oneFingerCircleClockwise }
        }
        var longerCircle: GestureKind?
        for frame in circleFrames(clockwise: true, loops: 1.5) {
            if circleRecognizer.update(frame) == .oneFingerCircleClockwise { longerCircle = .oneFingerCircleClockwise }
        }

        #expect(tooEarly == nil)
        #expect(long == .oneFingerLongTouch)
        #expect(oneCircle == nil)
        #expect(longerCircle == .oneFingerCircleClockwise)
    }


    @Test func doesNotTurnTipTapAnchorReleaseIntoRegionTap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
            .init(id: 2, x: 0.62, y: 0.54),
        ]))
        let tipTap = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        let release = recognizer.update(TouchFrame(time: 0.20, touches: []))

        #expect(tipTap == .tipTapRight)
        #expect(release == nil)
    }

    @Test func recognizesTwoFingerSwipeDirections() {
        var leftRecognizer = GestureRecognizer()
        _ = leftRecognizer.update(twoFingerFrame(time: 0.0, x: 0.70, y: 0.50))
        let left = leftRecognizer.update(twoFingerFrame(time: 0.12, x: 0.35, y: 0.50))

        var rightRecognizer = GestureRecognizer()
        _ = rightRecognizer.update(twoFingerFrame(time: 0.0, x: 0.30, y: 0.50))
        let right = rightRecognizer.update(twoFingerFrame(time: 0.12, x: 0.65, y: 0.50))

        var upRecognizer = GestureRecognizer()
        _ = upRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.70))
        let up = upRecognizer.update(twoFingerFrame(time: 0.12, x: 0.50, y: 0.35))

        var downRecognizer = GestureRecognizer()
        _ = downRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.30))
        let down = downRecognizer.update(twoFingerFrame(time: 0.12, x: 0.50, y: 0.65))

        #expect(left == .twoFingerSwipeLeft)
        #expect(right == .twoFingerSwipeRight)
        #expect(up == .twoFingerSwipeUp)
        #expect(down == .twoFingerSwipeDown)
    }

    @Test func recognizesTwoFingerSwipeFromEdges() {
        var leftRecognizer = GestureRecognizer()
        _ = leftRecognizer.update(twoFingerFrame(time: 0.0, x: 0.04, y: 0.50))
        let left = leftRecognizer.update(twoFingerFrame(time: 0.12, x: 0.30, y: 0.50))

        var topRecognizer = GestureRecognizer()
        _ = topRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.04))
        let top = topRecognizer.update(twoFingerFrame(time: 0.12, x: 0.50, y: 0.30))

        #expect(left == .twoFingerSwipeFromLeftEdge)
        #expect(top == .twoFingerSwipeFromTopEdge)
    }

    @Test func recognizesContinuousEdgeSwipes() {
        var oneRecognizer = GestureRecognizer()
        _ = oneRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.04, y: 0.65),
        ]))
        let one = oneRecognizer.update(TouchFrame(time: 0.12, touches: [.init(id: 1, x: 0.04, y: 0.30)]))
        let oneRelease = oneRecognizer.update(TouchFrame(time: 0.15, touches: []))

        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.96))
        let two = twoRecognizer.update(twoFingerFrame(time: 0.12, x: 0.25, y: 0.96))
        let twoRelease = twoRecognizer.update(TouchFrame(time: 0.15, touches: []))

        #expect(one == .oneFingerSwipeUpOnLeftEdge)
        #expect(two == .twoFingerSwipeLeftOnBottomEdge)
        #expect(oneRelease == .releaseLastFingerAfterOneFinger)
        #expect(twoRelease == .releaseLastFingerAfterTwoFingers)
    }

    @Test func retriggersContinuousEdgeSwipeOnAdditionalTravel() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.04, y: 0.90),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.04, y: 0.68),
        ]))
        let second = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.04, y: 0.45),
        ]))

        #expect(first == .oneFingerSwipeUpOnLeftEdge)
        #expect(second == .oneFingerSwipeUpOnLeftEdge)
    }

    @Test func recognizesTwoFingerPinchInAndOut() {
        var pinchInRecognizer = GestureRecognizer()
        _ = pinchInRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.30, y: 0.50),
            .init(id: 2, x: 0.70, y: 0.50),
        ]))
        let pinchIn = pinchInRecognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.43, y: 0.50),
            .init(id: 2, x: 0.57, y: 0.50),
        ]))

        var pinchOutRecognizer = GestureRecognizer()
        _ = pinchOutRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.43, y: 0.50),
            .init(id: 2, x: 0.57, y: 0.50),
        ]))
        let pinchOut = pinchOutRecognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.25, y: 0.50),
            .init(id: 2, x: 0.75, y: 0.50),
        ]))

        #expect(pinchIn == .twoFingerPinchIn)
        #expect(pinchOut == .twoFingerPinchOut)
    }

    @Test func recognizesTwoAndThreeFingerTapOnRelease() {
        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let two = twoRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let three = threeRecognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(two == .twoFingerTap)
        #expect(three == .threeFingerTap)
    }

    @Test func recognizesThreeFingerTapTopAndBottomOnRelease() {
        var topRecognizer = GestureRecognizer()
        _ = topRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.18))
        let top = topRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var bottomRecognizer = GestureRecognizer()
        _ = bottomRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.82))
        let bottom = bottomRecognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(top == .threeFingerTapTop)
        #expect(bottom == .threeFingerTapBottom)
    }

    @Test func recognizesTwoAndThreeFingerDoubleTap() {
        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(twoFingerFrame(time: 0.00, x: 0.50, y: 0.50))
        _ = twoRecognizer.update(TouchFrame(time: 0.10, touches: []))
        _ = twoRecognizer.update(twoFingerFrame(time: 0.24, x: 0.51, y: 0.50))
        let two = twoRecognizer.update(TouchFrame(time: 0.34, touches: []))

        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(threeFingerFrame(time: 0.00, x: 0.50, y: 0.50))
        _ = threeRecognizer.update(TouchFrame(time: 0.10, touches: []))
        _ = threeRecognizer.update(threeFingerFrame(time: 0.24, x: 0.51, y: 0.50))
        let three = threeRecognizer.update(TouchFrame(time: 0.34, touches: []))

        #expect(two == .twoFingerDoubleTap)
        #expect(three == .threeFingerDoubleTap)
    }

    @Test func recognizesTwoAndThreeFingerLongTouch() {
        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let two = twoRecognizer.update(twoFingerFrame(time: 0.55, x: 0.51, y: 0.50))

        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let three = threeRecognizer.update(threeFingerFrame(time: 0.55, x: 0.51, y: 0.50))

        #expect(two == .twoFingerLongTouch)
        #expect(three == .threeFingerLongTouch)
    }

    @Test func recognizesTwoAndThreeFingerTouchStart() {
        var twoRecognizer = GestureRecognizer()
        let two = twoRecognizer.update(twoFingerFrame(time: 0.0, x: 0.50, y: 0.50))

        var threeRecognizer = GestureRecognizer()
        let three = threeRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.50))

        #expect(two == .twoFingerTouchStart)
        #expect(three == .threeFingerTouchStart)
    }

    @Test func recognizesThreeFourAndFiveFingerPinchInAndOut() {
        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(spreadFrame(time: 0.0, count: 3, centerX: 0.50, centerY: 0.50, spacing: 0.18))
        let three = threeRecognizer.update(spreadFrame(time: 0.18, count: 3, centerX: 0.50, centerY: 0.50, spacing: 0.07))

        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(spreadFrame(time: 0.0, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.08))
        let four = fourRecognizer.update(spreadFrame(time: 0.18, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.16))

        var fiveRecognizer = GestureRecognizer()
        _ = fiveRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.18))
        let five = fiveRecognizer.update(spreadFrame(time: 0.18, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.07))

        #expect(three == .threeFingerPinchIn)
        #expect(four == .fourFingerPinchOut)
        #expect(five == .fiveFingerPinchIn)
    }

    @Test func recognizesTwoFingerRotateLeftAndRight() {
        var leftRecognizer = GestureRecognizer()
        _ = leftRecognizer.update(twoFingerRotationFrame(time: 0.0, angle: 0.0))
        let left = leftRecognizer.update(twoFingerRotationFrame(time: 0.18, angle: 0.65))

        var rightRecognizer = GestureRecognizer()
        _ = rightRecognizer.update(twoFingerRotationFrame(time: 0.0, angle: 0.0))
        let right = rightRecognizer.update(twoFingerRotationFrame(time: 0.18, angle: -0.65))

        #expect(left == .rotateLeft)
        #expect(right == .rotateRight)
    }

    @Test func doesNotTreatPinchAsRotate() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 2, x: 0.65, y: 0.50),
        ]))
        let gesture = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.47, y: 0.50),
            .init(id: 2, x: 0.53, y: 0.50),
        ]))

        #expect(gesture == .twoFingerPinchIn)
    }

    @Test func recognizesFourFingerTapDoubleTapLongTouchAndTouchStart() {
        var startRecognizer = GestureRecognizer()
        let start = startRecognizer.update(spreadFrame(time: 0.0, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))

        var tapRecognizer = GestureRecognizer()
        _ = tapRecognizer.update(spreadFrame(time: 0.0, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let tap = tapRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var doubleRecognizer = GestureRecognizer()
        _ = doubleRecognizer.update(spreadFrame(time: 0.00, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        _ = doubleRecognizer.update(TouchFrame(time: 0.10, touches: []))
        _ = doubleRecognizer.update(spreadFrame(time: 0.24, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let double = doubleRecognizer.update(TouchFrame(time: 0.34, touches: []))

        var longRecognizer = GestureRecognizer()
        _ = longRecognizer.update(spreadFrame(time: 0.0, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let long = longRecognizer.update(spreadFrame(time: 0.55, count: 4, centerX: 0.51, centerY: 0.50, spacing: 0.04))

        #expect(start == .fourFingerTouchStart)
        #expect(tap == .fourFingerTap)
        #expect(double == .fourFingerDoubleTap)
        #expect(long == .fourFingerLongTouch)
    }

    @Test func recognizesFourAndFiveFingerSwipeDirections() {
        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(spreadFrame(time: 0.0, count: 4, centerX: 0.70, centerY: 0.50, spacing: 0.04))
        let four = fourRecognizer.update(spreadFrame(time: 0.12, count: 4, centerX: 0.35, centerY: 0.50, spacing: 0.04))

        var fiveRecognizer = GestureRecognizer()
        _ = fiveRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.50, centerY: 0.30, spacing: 0.04))
        let five = fiveRecognizer.update(spreadFrame(time: 0.12, count: 5, centerX: 0.50, centerY: 0.65, spacing: 0.04))

        #expect(four == .fourFingerSwipeLeft)
        #expect(five == .fiveFingerSwipeDown)
    }

    @Test func recognizesDraggingMoveWholeHandAndTriangleSwipe() {
        var dragRecognizer = GestureRecognizer()
        _ = dragRecognizer.update(threeFingerFrame(time: 0.0, x: 0.40, y: 0.50))
        let drag = dragRecognizer.update(threeFingerFrame(time: 0.45, x: 0.62, y: 0.50))

        var moveRecognizer = GestureRecognizer()
        _ = moveRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.40, centerY: 0.50, spacing: 0.04))
        let move = moveRecognizer.update(spreadFrame(time: 0.45, count: 5, centerX: 0.62, centerY: 0.50, spacing: 0.04))

        var wholeHandRecognizer = GestureRecognizer()
        let wholeHand = wholeHandRecognizer.update(spreadFrame(time: 0.0, count: 11, centerX: 0.50, centerY: 0.50, spacing: 0.01))

        var triangleRecognizer = GestureRecognizer()
        _ = triangleRecognizer.update(threeFingerFrame(time: 0.0, x: 0.50, y: 0.50))
        let triangle = triangleRecognizer.update(threeFingerFrame(time: 0.12, x: 0.25, y: 0.25))

        #expect(drag == .threeFingerDragging)
        #expect(move == .fiveFingerTouchMove)
        #expect(wholeHand == .wholeHandTap)
        #expect(triangle == .triangleSwipeTopLeftCorner)
    }

    @Test func recognizesCustomSequenceFirstTouchReleaseAndDrawing() {
        var sequenceRecognizer = GestureRecognizer()
        _ = sequenceRecognizer.update(spreadFrame(time: 0.00, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.06))
        _ = sequenceRecognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 2, x: 0.47, y: 0.50),
            .init(id: 3, x: 0.53, y: 0.50),
            .init(id: 4, x: 0.59, y: 0.50),
        ]))
        _ = sequenceRecognizer.update(TouchFrame(time: 0.16, touches: [
            .init(id: 3, x: 0.53, y: 0.50),
            .init(id: 4, x: 0.59, y: 0.50),
        ]))
        _ = sequenceRecognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 4, x: 0.59, y: 0.50),
        ]))
        let sequence = sequenceRecognizer.update(TouchFrame(time: 0.32, touches: []))

        var releaseRecognizer = GestureRecognizer()
        _ = releaseRecognizer.update(spreadFrame(time: 0.00, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let release = releaseRecognizer.update(spreadFrame(time: 0.10, count: 3, centerX: 0.50, centerY: 0.50, spacing: 0.04))

        var drawingRecognizer = GestureRecognizer()
        _ = drawingRecognizer.update(threeFingerFrame(time: 0.00, x: 0.35, y: 0.50))
        _ = drawingRecognizer.update(threeFingerFrame(time: 0.10, x: 0.45, y: 0.35))
        let drawing = drawingRecognizer.update(threeFingerFrame(time: 0.20, x: 0.58, y: 0.55))

        #expect(sequence == .customTapSequence)
        #expect(release == .firstTouchThenRelease)
        #expect(drawing == .threeFingerDrawing)
    }

    @Test func recordsFirstTouchThenReleaseCounts() {
        var recognizer = GestureRecognizer(configuration: .init(firstTouchThenReleaseRules: [
            .init(firstTouchFingerCount: 4, releasedFingerCount: 1),
        ]))
        _ = recognizer.update(spreadFrame(time: 0.00, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let gesture = recognizer.update(spreadFrame(time: 0.10, count: 3, centerX: 0.50, centerY: 0.50, spacing: 0.04))

        #expect(gesture == .firstTouchThenRelease)
        #expect(recognizer.lastFirstTouchFingerCount == 4)
        #expect(recognizer.lastReleasedFingerCount == 1)
    }

    @Test func recordsCustomTapSequenceOrder() {
        var recognizer = GestureRecognizer(configuration: .init(customTapSequences: [[2, 1, 4, 3]]))
        _ = recognizer.update(spreadFrame(time: 0.00, count: 4, centerX: 0.50, centerY: 0.50, spacing: 0.06))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.41, y: 0.50),
            .init(id: 3, x: 0.53, y: 0.50),
            .init(id: 4, x: 0.59, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.16, touches: [
            .init(id: 3, x: 0.53, y: 0.50),
            .init(id: 4, x: 0.59, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 3, x: 0.53, y: 0.50),
        ]))
        let sequence = recognizer.update(TouchFrame(time: 0.32, touches: []))

        #expect(sequence == .customTapSequence)
        #expect(recognizer.lastCustomTapSequence == [2, 1, 4, 3])
    }

    @Test func recognizesCustomDrawingTemplateOnRelease() {
        var recognizer = GestureRecognizer(configuration: .init(drawingTemplates: [
            .init(name: "right", points: [.init(x: 0, y: 0), .init(x: 1, y: 0)]),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.20, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.20, touches: [
            .init(id: 1, x: 0.80, y: 0.52),
        ]))
        let drawing = recognizer.update(TouchFrame(time: 0.40, touches: []))

        #expect(drawing == .customDrawing)
        #expect(recognizer.lastDrawingName == "right")
    }

    @Test func recognizesFiveFingerTapLongTouchAndTouchStart() {
        var startRecognizer = GestureRecognizer()
        let start = startRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.04))

        var tapRecognizer = GestureRecognizer()
        _ = tapRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let tap = tapRecognizer.update(TouchFrame(time: 0.12, touches: []))

        var longRecognizer = GestureRecognizer()
        _ = longRecognizer.update(spreadFrame(time: 0.0, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.04))
        let long = longRecognizer.update(spreadFrame(time: 0.55, count: 5, centerX: 0.51, centerY: 0.50, spacing: 0.04))

        #expect(start == .fiveFingerTouchStart)
        #expect(tap == .fiveFingerTap)
        #expect(long == .fiveFingerLongTouch)
    }

    @Test func recognizesClickAndForceClickByFingerCount() {
        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.46, y: 0.50, pressure: 0.10),
            .init(id: 2, x: 0.54, y: 0.50, pressure: 0.10),
        ]))
        let two = twoRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.46, y: 0.50, pressure: 0.55),
            .init(id: 2, x: 0.54, y: 0.50, pressure: 0.43),
        ]))

        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(pressFrame(time: 0.0, count: 3, pressure: 0.10))
        let three = threeRecognizer.update(pressFrame(time: 0.06, count: 3, pressure: 0.86))

        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(pressFrame(time: 0.0, count: 4, pressure: 0.10))
        let four = fourRecognizer.update(pressFrame(time: 0.06, count: 4, pressure: 0.55))

        var fiveRecognizer = GestureRecognizer()
        _ = fiveRecognizer.update(pressFrame(time: 0.0, count: 5, pressure: 0.10))
        let five = fiveRecognizer.update(pressFrame(time: 0.06, count: 5, pressure: 0.86))

        #expect(two == .twoFingerClick)
        #expect(three == .threeFingerForceClick)
        #expect(four == .fourFingerClick)
        #expect(five == .fiveFingerForceClick)
    }

    @Test func recognizesTwoFingerClickWithBothFingersSame() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(pressFrame(time: 0.0, count: 2, pressure: 0.10))
        let gesture = recognizer.update(pressFrame(time: 0.06, count: 2, pressure: 0.55))

        #expect(gesture == .twoFingerClickBothFingersSame)
    }

    @Test func recognizesTouchReleaseAfterPressureClickWithoutTap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(pressFrame(time: 0.0, count: 2, pressure: 0.10))
        let click = recognizer.update(pressFrame(time: 0.06, count: 2, pressure: 0.55))
        let release = recognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(click == .twoFingerClickBothFingersSame)
        #expect(release == .releaseLastFingerAfterTwoFingers)
    }

    @Test func recognizesThreeAndFourFingerClickHold() {
        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(pressFrame(time: 0.0, count: 3, pressure: 0.10))
        let three = threeRecognizer.update(pressFrame(time: 0.55, count: 3, pressure: 0.55))

        var fourRecognizer = GestureRecognizer()
        _ = fourRecognizer.update(pressFrame(time: 0.0, count: 4, pressure: 0.10))
        let four = fourRecognizer.update(pressFrame(time: 0.55, count: 4, pressure: 0.55))

        #expect(three == .threeFingerClickHold)
        #expect(four == .fourFingerClickHold)
    }

    @Test func recognizesPressureSplitClicks() {
        var twoRecognizer = GestureRecognizer()
        _ = twoRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.46, y: 0.50, pressure: 0.10),
            .init(id: 2, x: 0.54, y: 0.50, pressure: 0.10),
        ]))
        let two = twoRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.46, y: 0.50, pressure: 0.68),
            .init(id: 2, x: 0.54, y: 0.50, pressure: 0.42),
        ]))

        var threeRecognizer = GestureRecognizer()
        _ = threeRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.42, y: 0.50, pressure: 0.10),
            .init(id: 2, x: 0.50, y: 0.50, pressure: 0.10),
            .init(id: 3, x: 0.58, y: 0.50, pressure: 0.10),
        ]))
        let three = threeRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.42, y: 0.50, pressure: 0.40),
            .init(id: 2, x: 0.50, y: 0.50, pressure: 0.72),
            .init(id: 3, x: 0.58, y: 0.50, pressure: 0.41),
        ]))

        #expect(two == .twoFingerClickLeftFingerHarder)
        #expect(three == .threeFingerClickMiddleFingerHarder)
    }

    @Test func recognizesSingleAndCornerForceClick() {
        var singleRecognizer = GestureRecognizer()
        _ = singleRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.10),
        ]))
        let single = singleRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.50, y: 0.50, pressure: 0.86),
        ]))

        var cornerRecognizer = GestureRecognizer()
        _ = cornerRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.90, y: 0.90, pressure: 0.10),
        ]))
        let corner = cornerRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.90, y: 0.90, pressure: 0.55),
        ]))

        #expect(single == .singleFingerForceClick)
        #expect(corner == .cornerClickBottomRight)
    }

    @Test func recognizesThreeFingerClickSwipe() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(pressFrame(time: 0.0, count: 3, pressure: 0.10, centerX: 0.50, centerY: 0.50).forGestureRecognition)
        _ = recognizer.update(pressFrame(time: 0.06, count: 3, pressure: 0.55, centerX: 0.50, centerY: 0.50).forGestureRecognition)
        let gesture = recognizer.update(pressFrame(time: 0.16, count: 3, pressure: 0.45, centerX: 0.50, centerY: 0.58).forGestureRecognition)

        #expect(gesture == .threeFingerClickSwipeUp)
    }

    @Test func recognizesThreeFingerClickSwipeDown() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(pressFrame(time: 0.0, count: 3, pressure: 0.10, centerX: 0.50, centerY: 0.50).forGestureRecognition)
        _ = recognizer.update(pressFrame(time: 0.06, count: 3, pressure: 0.55, centerX: 0.50, centerY: 0.50).forGestureRecognition)
        let gesture = recognizer.update(pressFrame(time: 0.16, count: 3, pressure: 0.45, centerX: 0.50, centerY: 0.42).forGestureRecognition)

        #expect(gesture == .threeFingerClickSwipeDown)
    }

    @Test func recognizesThreeFingerClickSwipeAfterUnevenPressureClick() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.50, pressure: 0.10),
            .init(id: 2, x: 0.50, y: 0.50, pressure: 0.10),
            .init(id: 3, x: 0.58, y: 0.50, pressure: 0.10),
        ]).forGestureRecognition)
        let click = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.42, y: 0.50, pressure: 0.72),
            .init(id: 2, x: 0.50, y: 0.50, pressure: 0.41),
            .init(id: 3, x: 0.58, y: 0.50, pressure: 0.39),
        ]).forGestureRecognition)
        let swipe = recognizer.update(TouchFrame(time: 0.16, touches: [
            .init(id: 1, x: 0.42, y: 0.58, pressure: 0.44),
            .init(id: 2, x: 0.50, y: 0.58, pressure: 0.33),
            .init(id: 3, x: 0.58, y: 0.58, pressure: 0.30),
        ]).forGestureRecognition)

        #expect(click == .threeFingerClickLeftFingerHarder)
        #expect(swipe == .threeFingerClickSwipeUp)
    }

    @Test func recognizesThreeFingerClickSwipeFromSequentialPressureTouches() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 0, x: 0.315, y: 0.358, pressure: 0.12),
        ]).forGestureRecognition)
        _ = recognizer.update(TouchFrame(time: 0.01, touches: [
            .init(id: 2, x: 0.316, y: 0.359, pressure: 0.51),
        ]).forGestureRecognition)
        _ = recognizer.update(TouchFrame(time: 0.02, touches: [
            .init(id: 0, x: 0.592, y: 0.522, pressure: 0.14),
            .init(id: 2, x: 0.317, y: 0.359, pressure: 0.72),
        ]).forGestureRecognition)
        let click = recognizer.update(TouchFrame(time: 0.03, touches: [
            .init(id: 2, x: 0.594, y: 0.523, pressure: 0.48),
            .init(id: 3, x: 0.313, y: 0.356, pressure: 0.72),
            .init(id: 0, x: 0.429, y: 0.486, pressure: 0.45),
        ]).forGestureRecognition)
        let swipe = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 2, x: 0.594, y: 0.603, pressure: 0.42),
            .init(id: 3, x: 0.313, y: 0.436, pressure: 0.66),
            .init(id: 0, x: 0.429, y: 0.566, pressure: 0.39),
        ]).forGestureRecognition)

        #expect(click == .threeFingerClickLeftFingerHarder)
        #expect(swipe == .threeFingerClickSwipeUp)
    }

    @Test func recognizesTwoFingerTipSwipeDirections() {
        var upRecognizer = GestureRecognizer()
        _ = upRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.42, y: 0.50),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let up = upRecognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.42, y: 0.28),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        var rightRecognizer = GestureRecognizer()
        _ = rightRecognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.42, y: 0.50),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let right = rightRecognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.56, y: 0.50),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        #expect(up == .tipSwipeLeftFingerUp)
        #expect(right == .tipSwipeLeftFingerRight)
    }

    @Test func recognizesTwoFingerFixedTipSwipeDirections() {
        var downRecognizer = GestureRecognizer()
        _ = downRecognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.50),
        ]))
        _ = downRecognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.38, y: 0.50),
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.50),
        ]))
        let down = downRecognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.38, y: 0.70),
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.50),
        ]))

        #expect(down == .tipSwipeLeftFingerDown)
    }

    @Test func recognizesTipTapRight() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.45, y: 0.50),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.45, y: 0.50),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func recognizesTipTapRightFromAnchorThenSecondFingerTap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.0, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
            .init(id: 2, x: 0.62, y: 0.54),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func recognizesOneFingerTipTapAcrossTransientFingerIDs() {
        func run(anchorX: Double, tapX: Double, swap: Bool) -> (times: [Int], gestures: [GestureKind]) {
            var recognizer = GestureRecognizer(
                configuration: .init(
                    enabledTipTapGestures: [.tipTapLeft, .tipTapRight],
                    enabledGestures: [.tipTapLeft, .tipTapRight]))
            func point(_ id: Int, _ x: Double, _ y: Double, _ pressure: Double = 0.70) -> TouchPoint {
                TouchPoint(id: id, x: x, y: y, pressure: pressure)
            }
            let anchor = point(2, anchorX, 0.615)
            func cycle(_ start: Double, _ transient: Int, _ fixed: Int) -> [TouchFrame] {
                let first = swap ? [point(transient, tapX, 0.536, 0.18), anchor] : [anchor, point(transient, tapX, 0.536, 0.18)]
                let next = swap ? [point(2, tapX, 0.536), point(fixed, anchorX, 0.615)] : [anchor, point(fixed, tapX, 0.536)]
                return [
                    TouchFrame(time: start, touches: first),
                    TouchFrame(time: start + 0.008, touches: next),
                    TouchFrame(time: start + 0.016, touches: next),
                    TouchFrame(time: start + 0.024, touches: [anchor]),
                ]
            }
            let frames =
                [TouchFrame(time: 0, touches: [anchor])]
                + cycle(0.080, 0, 3) + cycle(0.184, 4, 5)
            var times = [Int]()
            var gestures = [GestureKind]()
            for frame in frames {
                if let gesture = recognizer.update(frame), gesture == .tipTapLeft || gesture == .tipTapRight {
                    times.append(Int((frame.time * 1_000).rounded()))
                    gestures.append(gesture)
                }
            }
            return (times, gestures)
        }

        let right = run(anchorX: 0.369, tapX: 0.539, swap: true)
        let left = run(anchorX: 0.539, tapX: 0.369, swap: true)
        let addedID = run(anchorX: 0.369, tapX: 0.539, swap: false)
        #expect(right.times == [104, 208] && right.gestures == [.tipTapRight, .tipTapRight])
        #expect(left.times == [104, 208] && left.gestures == [.tipTapLeft, .tipTapLeft])
        #expect(addedID.times == [104, 208] && addedID.gestures == [.tipTapRight, .tipTapRight])
    }

    @Test func earlyOneFingerTipTapUsesPositionAndRejectsMovement() {
        func run(tapX: Double, swap: Bool, transient: Bool, release: Bool) -> (times: [Int], gestures: [GestureKind]) {
            var recognizer = GestureRecognizer(
                configuration: .init(
                    immediateTipTapRecognition: true,
                    enabledTipTapGestures: [.tipTapRight],
                    enabledGestures: [.tipTapRight],
                    earlyTipTapGestures: [.tipTapRight]))
            let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50)
            func point(_ id: Int, _ x: Double, _ y: Double) -> TouchPoint {
                TouchPoint(id: id, x: x, y: y)
            }
            let base = [
                TouchFrame(time: 0, touches: [anchor]),
                TouchFrame(time: 0.008, touches: [anchor, point(2, 0.55, 0.76)]),
                TouchFrame(time: 0.032, touches: [anchor]),
            ]
            let initialID = transient ? 0 : 3
            let initial = swap ? [point(initialID, 0.55, 0.76), anchor] : [anchor, point(initialID, 0.55, 0.76)]
            let next = swap ? [point(1, tapX, 0.76), point(3, 0.35, 0.50)] : [anchor, point(3, tapX, 0.76)]
            let frames =
                base + [
                    TouchFrame(time: 0.080, touches: initial), TouchFrame(time: 0.088, touches: next),
                    TouchFrame(time: 0.096, touches: next),
                ] + (release ? [TouchFrame(time: 0.104, touches: [anchor])] : [])
            var times = [Int]()
            var gestures = [GestureKind]()
            for frame in frames {
                if let gesture = recognizer.update(frame), gesture == .tipTapRight {
                    times.append(Int((frame.time * 1_000).rounded()))
                    gestures.append(gesture)
                }
            }
            return (times, gestures)
        }

        let swapped = run(tapX: 0.55, swap: true, transient: true, release: true)
        let addedID = run(tapX: 0.55, swap: false, transient: true, release: true)
        let moving = run(tapX: 0.5975, swap: false, transient: false, release: false)
        #expect(swapped.times == [32, 96] && swapped.gestures == [.tipTapRight, .tipTapRight])
        #expect(addedID.times == [32, 96] && addedID.gestures == [.tipTapRight, .tipTapRight])
        #expect(moving.times == [32] && moving.gestures == [.tipTapRight])
        #expect(run(tapX: 0.70, swap: true, transient: true, release: true).times == [32])
    }

    @Test func recognizesTipTapRightAfterHoldingAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.60, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.70, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
            .init(id: 2, x: 0.62, y: 0.54),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.78, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func tipTapRightIgnoresUnconfiguredSingleFingerForcePressure() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.06,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.12,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86),
                    .init(id: 2, x: 0.60, y: 0.54, pressure: 0.70),
                ]))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.18,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func configuredSingleFingerForceClickStillWins() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight],
                enabledGestures: [.tipTapRight, .singleFingerForceClick]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]))
        let click = recognizer.update(
            TouchFrame(
                time: 0.06,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.86)
                ]))

        #expect(click == .singleFingerForceClick)
    }

    @Test func tipTapUsesLatestSingleFingerAnchorAfterMovement() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(
            TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.12,
                touches: [
                    .init(id: 1, x: 0.61, y: 0.39, pressure: 0.30)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.18,
                touches: [
                    .init(id: 1, x: 0.61, y: 0.39, pressure: 0.30),
                    .init(id: 2, x: 0.74, y: 0.54, pressure: 0.20),
                ]))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.24,
                touches: [
                    .init(id: 1, x: 0.61, y: 0.39, pressure: 0.30)
                ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func tipTapSurvivesHeldAnchorAndRepeatedPressedTwoFingerFrames() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.40,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.30)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.46,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.70),
                    .init(id: 2, x: 0.60, y: 0.54, pressure: 0.70),
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.52,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.70),
                    .init(id: 2, x: 0.60, y: 0.54, pressure: 0.70),
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.58,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.70),
                    .init(id: 2, x: 0.60, y: 0.54, pressure: 0.70),
                ]))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.64,
                touches: [
                    .init(id: 1, x: 0.47, y: 0.39, pressure: 0.70)
                ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func rejectsTipTapWhenBothFingersDriftVerticallyAfterPeak() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.00,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.56,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67),
                    .init(id: 2, x: 0.61, y: 0.44, pressure: 0.64),
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.64,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.38, pressure: 0.67),
                    .init(id: 2, x: 0.61, y: 0.47, pressure: 0.64),
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.72,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.41, pressure: 0.67),
                    .init(id: 2, x: 0.61, y: 0.50, pressure: 0.64),
                ]))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.73,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.41, pressure: 0.67)
                ]))

        #expect(gesture == nil)
    }

    @Test func shortDragWithButtonAlreadyDownIsNotATipTap() {
        for pressed in [true, false] {
            var recognizer = GestureRecognizer(configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
            let anchor = TouchPoint(id: 1, x: 0.37, y: 0.24, pressure: 0.6)
            func feed(_ time: Double, _ touches: [TouchPoint], button: Bool) -> GestureKind? {
                var frame = TouchFrame(time: time, touches: touches)
                frame.trackpadButtonPressed = button
                return recognizer.update(frame)
            }
            _ = feed(0, [anchor], button: false)
            _ = feed(0.04, [anchor], button: pressed)
            _ = feed(0.10, [anchor, .init(id: 2, x: 0.57, y: 0.52)], button: pressed)
            _ = feed(0.14, [anchor, .init(id: 2, x: 0.61, y: 0.52)], button: pressed)
            #expect(feed(0.20, [anchor], button: false) == (pressed ? nil : .tipTapRight))
        }
    }

    @Test func rejectsTipTapWhenTappedFingerDragsBeforeRelease() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.50,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67)
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.56,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67),
                    .init(id: 2, x: 0.61, y: 0.44, pressure: 0.64),
                ]))
        _ = recognizer.update(
            TouchFrame(
                time: 0.64,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67),
                    .init(id: 2, x: 0.89, y: 0.72, pressure: 0.64),
                ]))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.65,
                touches: [
                    .init(id: 1, x: 0.455, y: 0.35, pressure: 0.67)
                ]))

        #expect(gesture == nil)
    }

    @Test func recognizesTipTapRightByAdditionalFingerDuration() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.40, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.45, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
            .init(id: 2, x: 0.62, y: 0.54),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.52, touches: [
            .init(id: 1, x: 0.45, y: 0.38),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func rejectsTipTapWhenAnchorFingerMovesLikeScrolling() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.45, y: 0.62),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.45, y: 0.50),
            .init(id: 2, x: 0.62, y: 0.50),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.45, y: 0.36),
        ]))

        #expect(gesture == nil)
    }

    @Test func rejectsTwoFingerToOneFingerTipTapWhenRemainingFingerMovedLikeScrolling() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.68),
            .init(id: 2, x: 0.56, y: 0.68),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.42, y: 0.38),
        ]))

        #expect(gesture == nil)
    }

    @Test func doesNotTurnPressureDuringPendingTipTapIntoTwoFingerClick() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 0, x: 0.244, y: 0.459, pressure: 0.10),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.04, touches: [
            .init(id: 0, x: 0.327, y: 0.728, pressure: 0.62),
            .init(id: 3, x: 0.245, y: 0.451, pressure: 0.10),
        ]))

        let intermediate = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 2, x: 0.326, y: 0.720, pressure: 0.66),
            .init(id: 3, x: 0.245, y: 0.451, pressure: 0.10),
        ]))
        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 3, x: 0.249, y: 0.449, pressure: 0.10),
        ]))

        #expect(intermediate == nil)
        #expect(gesture == .tipTapRight)
    }

    @Test func recognizesTipTapRightWhenTappedFingerIsBelowAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.25, y: 0.30),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.25, y: 0.30),
            .init(id: 2, x: 0.30, y: 0.58),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.25, y: 0.30),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func recognizesTipTapRightWhenTappedFingerIsAboveAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.25, y: 0.58),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.25, y: 0.58),
            .init(id: 2, x: 0.30, y: 0.30),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.25, y: 0.58),
        ]))

        #expect(gesture == .tipTapRight)
    }

    @Test func ignoresVerticalOnlyTipTapOffset() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.30),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.42, y: 0.30),
            .init(id: 2, x: 0.43, y: 0.62),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.42, y: 0.30),
        ]))

        #expect(gesture == nil)
    }

    @Test func recognizesRepeatedTipTapRightWithoutLiftingAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 2, x: 0.54, y: 0.75),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.54, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 3, x: 0.55, y: 0.76),
        ]))
        let second = recognizer.update(TouchFrame(time: 0.60, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))

        #expect(first == .tipTapRight)
        #expect(second == .tipTapRight)
    }

    @Test func suppressesTipTapBounceWithoutLiftingAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 2, x: 0.55, y: 0.76),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.16, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 3, x: 0.55, y: 0.76),
        ]))
        let bounce = recognizer.update(TouchFrame(time: 0.19, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))

        #expect(first == .tipTapRight)
        #expect(bounce == nil)
    }

    @Test func allowsRepeatedTipTapAfterShortPauseWithoutLiftingAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 2, x: 0.55, y: 0.76),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.21, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
            .init(id: 3, x: 0.55, y: 0.76),
        ]))
        let repeated = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.35, y: 0.50),
        ]))

        #expect(first == .tipTapRight)
        #expect(repeated == .tipTapRight)
    }

    @Test func recognizesRapidFixedTipTapsAtStableFrameTimesInBothDirections() {
        func run(tapX: Double, stableFrames: Int) -> (gestures: [GestureKind], indices: [Int]) {
            let expected = tapX > 0.35 ? GestureKind.tipTapRight : .tipTapLeft
            let action: GestureAction =
                expected == .tipTapRight
                ? .keyboardShortcut([.control, .tab])
                : .keyboardShortcut([.control, .shift, .tab])
            let profile = GestureProfile(rules: [
                .init(appName: "Test", appBundleID: "com.test.app", gesture: expected, action: action)
            ])
            var recognizer = GestureRecognizer(configuration: profile.recognitionConfiguration)
            let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50)
            let firstTap = TouchPoint(id: 2, x: tapX, y: 0.76)
            let secondTap = TouchPoint(id: 3, x: tapX, y: 0.76)
            var frames = [
                TouchFrame(time: 0.00, touches: [anchor]),
                TouchFrame(time: 0.008, touches: [anchor, firstTap]),
                TouchFrame(time: 0.032, touches: [anchor]),
            ]
            for sample in 0...stableFrames {
                frames.append(
                    TouchFrame(
                        time: 0.080 + Double(sample) * 0.008,
                        touches: [anchor, secondTap]))
            }
            frames.append(
                TouchFrame(
                    time: 0.080 + Double(stableFrames + 2) * 0.008,
                    touches: [anchor]))

            var gestures = [GestureKind]()
            var indices = [Int]()
            for (index, frame) in frames.enumerated() {
                if let gesture = recognizer.update(frame) {
                    gestures.append(gesture)
                    indices.append(index)
                }
            }
            return (gestures, indices)
        }

        let right = run(tapX: 0.55, stableFrames: 2)
        let left = run(tapX: 0.15, stableFrames: 2)
        let longer = run(tapX: 0.55, stableFrames: 3)
        #expect(right.gestures == [.oneFingerTouchStart, .tipTapRight, .tipTapRight])
        #expect(right.indices == [0, 2, 5])
        #expect(left.gestures == [.oneFingerTouchStart, .tipTapLeft, .tipTapLeft])
        #expect(left.indices == [0, 2, 5])
        #expect(longer.gestures == [.oneFingerTouchStart, .tipTapRight, .tipTapRight])
        #expect(longer.indices == [0, 2, 5])
    }

    @Test func requiresMoreThanOneStableFrameForEarlyTipTap() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                immediateTipTapRecognition: true,
                enabledTipTapGestures: [.tipTapRight],
                enabledGestures: [.tipTapRight],
                earlyTipTapGestures: [.tipTapRight]))
        let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50)
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [anchor]))
        _ = recognizer.update(TouchFrame(time: 0.008, touches: [anchor, .init(id: 2, x: 0.55, y: 0.76)]))
        #expect(recognizer.update(TouchFrame(time: 0.032, touches: [anchor])) == .tipTapRight)

        _ = recognizer.update(TouchFrame(time: 0.080, touches: [anchor, .init(id: 3, x: 0.55, y: 0.76)]))
        #expect(recognizer.update(TouchFrame(time: 0.088, touches: [anchor, .init(id: 3, x: 0.55, y: 0.76)])) == nil)
        #expect(recognizer.update(TouchFrame(time: 0.096, touches: [anchor])) == .tipTapRight)
    }

    @Test func protectsTipTapFromAnchorIDChangeAfterFirstRelease() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                immediateTipTapRecognition: true,
                enabledTipTapGestures: [.tipTapRight],
                enabledGestures: [.tipTapRight],
                earlyTipTapGestures: [.tipTapRight]))
        let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50)
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [anchor]))
        _ = recognizer.update(TouchFrame(time: 0.008, touches: [anchor, .init(id: 2, x: 0.55, y: 0.76)]))
        #expect(recognizer.update(TouchFrame(time: 0.032, touches: [anchor])) == .tipTapRight)

        let changedAnchor = TouchPoint(id: 9, x: 0.35, y: 0.50)
        _ = recognizer.update(TouchFrame(time: 0.080, touches: [changedAnchor, .init(id: 3, x: 0.55, y: 0.76)]))
        #expect(recognizer.update(TouchFrame(time: 0.088, touches: [changedAnchor, .init(id: 3, x: 0.55, y: 0.76)])) == nil)
        #expect(recognizer.update(TouchFrame(time: 0.096, touches: [changedAnchor, .init(id: 3, x: 0.55, y: 0.76)])) == nil)
        #expect(recognizer.update(TouchFrame(time: 0.104, touches: [changedAnchor])) == .tipTapRight)
    }

    @Test func recognizesFiveRapidPressedTipTapsWithHeldAnchorAndAfterLift() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50, pressure: 0.65)
        _ = recognizer.update(TouchFrame(time: 0, touches: [anchor]))

        for cycle in 0..<5 {
            let down = 0.008 + Double(cycle) * 0.072
            let tapped = TouchPoint(id: cycle + 2, x: 0.55, y: 0.76, pressure: 0.65)
            for sample in 0..<6 {
                _ = recognizer.update(TouchFrame(time: down + Double(sample) * 0.008, touches: [anchor, tapped]))
            }
            let result = recognizer.update(TouchFrame(time: down + 0.056, touches: [anchor]))
            #expect(result == .tipTapRight)
        }

        _ = recognizer.update(TouchFrame(time: 0.36, touches: []))
        _ = recognizer.update(TouchFrame(time: 0.40, touches: [anchor]))
        _ = recognizer.update(TouchFrame(time: 0.408, touches: [anchor, .init(id: 9, x: 0.55, y: 0.76, pressure: 0.65)]))
        let afterLift = recognizer.update(TouchFrame(time: 0.416, touches: [anchor]))
        #expect(afterLift == .tipTapRight)
    }

    @Test func suppressesRapidSameFingerTipTapBounceAfterMultipleDownFrames() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                enabledTipTapGestures: [.tipTapRight], enabledGestures: [.tipTapRight]))
        let anchor = TouchPoint(id: 1, x: 0.35, y: 0.50, pressure: 0.65)
        let tapped = TouchPoint(id: 2, x: 0.55, y: 0.76, pressure: 0.65)
        _ = recognizer.update(TouchFrame(time: 0, touches: [anchor]))
        for sample in 1...4 {
            _ = recognizer.update(TouchFrame(time: Double(sample) * 0.008, touches: [anchor, tapped]))
        }
        let first = recognizer.update(TouchFrame(time: 0.040, touches: [anchor]))
        for sample in 6...9 {
            _ = recognizer.update(TouchFrame(time: Double(sample) * 0.008, touches: [anchor, tapped]))
        }
        let bounce = recognizer.update(TouchFrame(time: 0.080, touches: [anchor]))

        #expect(first == .tipTapRight)
        #expect(bounce == nil)
    }

    @Test func suppressesRapidSameFingerTwoFingerTipTapBounce() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                immediateTipTapRecognition: true,
                enabledTipTapGestures: [.tipTapRightTwoFinger],
                enabledGestures: [.tipTapRightTwoFinger]))
        let anchors = [
            TouchPoint(id: 1, x: 0.30, y: 0.36, pressure: 0.32),
            TouchPoint(id: 2, x: 0.44, y: 0.36, pressure: 0.32),
        ]
        let tapped = TouchPoint(id: 3, x: 0.61, y: 0.52, pressure: 0.32)
        _ = recognizer.update(TouchFrame(time: 0, touches: anchors))
        let first = recognizer.update(TouchFrame(time: 0.008, touches: anchors + [tapped]))
        _ = recognizer.update(TouchFrame(time: 0.016, touches: anchors + [tapped]))
        _ = recognizer.update(TouchFrame(time: 0.024, touches: anchors + [tapped]))
        _ = recognizer.update(TouchFrame(time: 0.032, touches: anchors + [tapped]))
        _ = recognizer.update(TouchFrame(time: 0.040, touches: anchors))
        let bounce = recognizer.update(TouchFrame(time: 0.048, touches: anchors + [tapped]))

        #expect(first == .tipTapRightTwoFinger)
        #expect(bounce == nil)
    }

    @Test func recognizesFivePressedTwoFingerTipTapsImmediatelyWithHeldAnchors() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                immediateTipTapRecognition: true,
                enabledTipTapGestures: [.tipTapRightTwoFinger],
                enabledGestures: [.tipTapRightTwoFinger]))
        let anchors = [
            TouchPoint(id: 1, x: 0.30, y: 0.36, pressure: 0.67),
            TouchPoint(id: 2, x: 0.44, y: 0.36, pressure: 0.87),
        ]
        _ = recognizer.update(TouchFrame(time: 0, touches: anchors))

        for cycle in 0..<5 {
            let anchorStart = 0.008 + Double(cycle) * 0.104
            for sample in 0..<6 {
                _ = recognizer.update(TouchFrame(time: anchorStart + Double(sample) * 0.008, touches: anchors))
            }
            let tapped = TouchPoint(id: cycle + 3, x: 0.61, y: 0.52, pressure: 0.65)
            let result = recognizer.update(TouchFrame(time: anchorStart + 0.048, touches: anchors + [tapped]))
            #expect(result == .tipTapRightTwoFinger)
            for sample in 1..<6 {
                _ = recognizer.update(
                    TouchFrame(
                        time: anchorStart + 0.048 + Double(sample) * 0.008,
                        touches: anchors + [tapped]))
            }
            _ = recognizer.update(TouchFrame(time: anchorStart + 0.096, touches: anchors))
        }

        _ = recognizer.update(TouchFrame(time: 0.54, touches: []))
        _ = recognizer.update(TouchFrame(time: 0.56, touches: anchors))
        let afterLift = recognizer.update(
            TouchFrame(
                time: 0.568,
                touches: anchors + [
                    .init(id: 9, x: 0.61, y: 0.52, pressure: 0.65)
                ]))
        #expect(afterLift == .tipTapRightTwoFinger)
    }

    @Test func ignoresUnboundTwoFingerForcePressureForConfiguredTipTap() {
        var recognizer = GestureRecognizer(
            configuration: .init(
                immediateTipTapRecognition: true,
                enabledTipTapGestures: [.tipTapRightTwoFinger],
                enabledGestures: [.tipTapRightTwoFinger, .twoFingerClick]))
        let anchors = [
            TouchPoint(id: 1, x: 0.30, y: 0.36, pressure: 0.67),
            TouchPoint(id: 2, x: 0.44, y: 0.36, pressure: 0.87),
        ]
        _ = recognizer.update(TouchFrame(time: 0, touches: anchors))
        _ = recognizer.update(TouchFrame(time: 0.008, touches: anchors))

        let gesture = recognizer.update(
            TouchFrame(
                time: 0.016,
                touches: anchors + [
                    .init(id: 3, x: 0.61, y: 0.52, pressure: 0.65)
                ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRight() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
            .init(id: 3, x: 0.68, y: 0.51),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRightImmediatelyWhenConfigured() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.64, y: 0.51),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
        #expect(recognizer.lastTipTapTouchDuration == 0)
    }

    @Test func recognizesTwoFingerFixedTipTapRightImmediatelyWithHighAnchorPressure() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 2, x: 0.50, y: 0.64, pressure: 0.71),
            .init(id: 3, x: 0.68, y: 0.65, pressure: 0.70),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 2, x: 0.50, y: 0.64, pressure: 0.75),
            .init(id: 4, x: 0.82, y: 0.65, pressure: 0.26),
            .init(id: 3, x: 0.68, y: 0.65, pressure: 0.74),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRightAfterHighPressurePeak() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 2, x: 0.50, y: 0.64, pressure: 0.71),
            .init(id: 3, x: 0.68, y: 0.65, pressure: 0.70),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 2, x: 0.50, y: 0.64, pressure: 0.75),
            .init(id: 4, x: 0.82, y: 0.65, pressure: 0.26),
            .init(id: 3, x: 0.68, y: 0.65, pressure: 0.74),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 2, x: 0.50, y: 0.64, pressure: 0.74),
            .init(id: 3, x: 0.68, y: 0.65, pressure: 0.73),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesRepeatedTwoFingerFixedTipTapImmediatelyWithoutLiftingAnchors() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.64, y: 0.51),
        ]))
        let releaseFirstTap = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let second = recognizer.update(TouchFrame(time: 0.22, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 4, x: 0.64, y: 0.51),
        ]))

        #expect(first == .tipTapRightTwoFinger)
        #expect(releaseFirstTap == nil)
        #expect(second == .tipTapRightTwoFinger)
    }

    @Test func recognizesRepeatedTwoFingerFixedTipTapFromRecentAnchorAfterBriefLift() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let first = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.68, y: 0.51),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.14, touches: []))

        let second = recognizer.update(TouchFrame(time: 0.50, touches: [
            .init(id: 4, x: 0.43, y: 0.49, pressure: 0.62),
            .init(id: 5, x: 0.59, y: 0.50, pressure: 0.58),
            .init(id: 6, x: 0.70, y: 0.54, pressure: 0.40),
        ]))

        #expect(first == .tipTapRightTwoFinger)
        #expect(second == .tipTapRightTwoFinger)
    }

    @Test func expiresRecentTwoFingerFixedTipTapAnchor() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: []))

        let gesture = recognizer.update(TouchFrame(time: 0.56, touches: [
            .init(id: 3, x: 0.43, y: 0.49),
            .init(id: 4, x: 0.59, y: 0.50),
            .init(id: 5, x: 0.70, y: 0.54),
        ]))

        #expect(gesture == .threeFingerTouchStart)
    }

    @Test func doesNotReuseRecentTwoFingerFixedTipTapAnchorAcrossDevices() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, device: .magicMouse, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, device: .magicMouse, touches: []))

        let gesture = recognizer.update(TouchFrame(time: 0.20, touches: [
            .init(id: 3, x: 0.43, y: 0.49),
            .init(id: 4, x: 0.59, y: 0.50),
            .init(id: 5, x: 0.70, y: 0.54),
        ]))

        #expect(gesture == .threeFingerTouchStart)
    }

    @Test func doesNotImmediatelyRecognizeOneFingerTipTapWhenConfigured() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        #expect(gesture == nil)
    }

    @Test func doesNotTrackTipTapWhenNoTipTapGesturesAreEnabled() {
        var recognizer = GestureRecognizer(configuration: .init(enabledTipTapGestures: []))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))

        #expect(gesture == nil)
    }

    @Test func recognizesTwoFingerFixedTipTapRightWithSlightAnchorDrift() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.45, y: 0.50),
            .init(id: 2, x: 0.55, y: 0.52),
            .init(id: 3, x: 0.61, y: 0.51),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.45, y: 0.50),
            .init(id: 2, x: 0.55, y: 0.52),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRightNearOuterAnchor() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.61, y: 0.51),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRightWithVerticalOffset() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.32),
            .init(id: 2, x: 0.58, y: 0.68),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.32),
            .init(id: 2, x: 0.58, y: 0.68),
            .init(id: 3, x: 0.64, y: 0.20),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.32),
            .init(id: 2, x: 0.58, y: 0.68),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapRightWhenAnchorsArePlacedSequentially() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.64, y: 0.52),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesSequentialTwoFingerFixedTipTapImmediatelyWhenConfigured() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        let secondFinger = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        let gesture = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
            .init(id: 3, x: 0.64, y: 0.52),
        ]))

        #expect(secondFinger == nil)
        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesSequentialTwoFingerFixedTipTapImmediatelyWithHighAnchorPressure() {
        var recognizer = GestureRecognizer(configuration: .init(immediateTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.68),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.82),
            .init(id: 2, x: 0.484, y: 0.500, pressure: 0.72),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 0, x: 0.701, y: 0.645, pressure: 0.26),
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.82),
            .init(id: 2, x: 0.484, y: 0.500, pressure: 0.72),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesSequentialTwoFingerFixedTipTapAfterHighPressurePeak() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.68),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.82),
            .init(id: 2, x: 0.484, y: 0.500, pressure: 0.72),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 0, x: 0.701, y: 0.645, pressure: 0.26),
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.82),
            .init(id: 2, x: 0.484, y: 0.500, pressure: 0.72),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 3, x: 0.383, y: 0.320, pressure: 0.82),
            .init(id: 2, x: 0.484, y: 0.500, pressure: 0.72),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapLeftWhenAnchorsArePlacedSequentially() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.58, y: 0.48),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.58, y: 0.48),
            .init(id: 2, x: 0.42, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.58, y: 0.48),
            .init(id: 2, x: 0.42, y: 0.50),
            .init(id: 3, x: 0.36, y: 0.52),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.58, y: 0.48),
            .init(id: 2, x: 0.42, y: 0.50),
        ]))

        #expect(gesture == .tipTapLeftTwoFinger)
    }

    @Test func recognizesTwoFingerFixedTipTapAfterAnchorsSettle() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.58, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.42, touches: [
            .init(id: 1, x: 0.43, y: 0.49),
            .init(id: 2, x: 0.59, y: 0.51),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.48, touches: [
            .init(id: 1, x: 0.43, y: 0.49),
            .init(id: 2, x: 0.59, y: 0.51),
            .init(id: 3, x: 0.65, y: 0.52),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.54, touches: [
            .init(id: 1, x: 0.43, y: 0.49),
            .init(id: 2, x: 0.59, y: 0.51),
        ]))

        #expect(gesture == .tipTapRightTwoFinger)
    }

    @Test func doesNotTurnTwoFingerFixedTipTapAnchorReleaseIntoOneFingerTipTap() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
            .init(id: 3, x: 0.68, y: 0.51),
        ]))
        let fixedTipTap = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.52, y: 0.50),
        ]))
        let anchorRelease = recognizer.update(TouchFrame(time: 0.20, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        let fullRelease = recognizer.update(TouchFrame(time: 0.26, touches: []))

        #expect(fixedTipTap == .tipTapRightTwoFinger)
        #expect(anchorRelease == nil)
        #expect(fullRelease == nil)
    }

    @Test func recognizesTwoFingerFixedTipTapMiddle() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.40, y: 0.48),
            .init(id: 2, x: 0.62, y: 0.50),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.40, y: 0.48),
            .init(id: 2, x: 0.62, y: 0.50),
            .init(id: 3, x: 0.51, y: 0.51),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.40, y: 0.48),
            .init(id: 2, x: 0.62, y: 0.50),
        ]))

        #expect(gesture == .tipTapMiddle)
    }

    @Test func recognizesThreeFingerFixedTipTapLeft() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.52, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.55),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.52, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.55),
            .init(id: 4, x: 0.25, y: 0.50),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.52, y: 0.50),
            .init(id: 3, x: 0.62, y: 0.55),
        ]))

        #expect(gesture == .tipTapLeftThreeFinger)
    }

    @Test func recognizesFourFingerFixedTipTapLeft() {
        var recognizer = GestureRecognizer(configuration: .init(fourFingerTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.50, y: 0.49),
            .init(id: 3, x: 0.58, y: 0.53),
            .init(id: 4, x: 0.66, y: 0.57),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.50, y: 0.49),
            .init(id: 3, x: 0.58, y: 0.53),
            .init(id: 4, x: 0.66, y: 0.57),
            .init(id: 5, x: 0.25, y: 0.35),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.50, y: 0.49),
            .init(id: 3, x: 0.58, y: 0.53),
            .init(id: 4, x: 0.66, y: 0.57),
        ]))

        #expect(gesture == .tipTapLeftFourFinger)
    }

    @Test func recognizesFourFingerFixedTipTapRightImmediatelyWhenConfigured() {
        var recognizer = GestureRecognizer(configuration: .init(
            immediateTipTapRecognition: true,
            enabledTipTapGestures: [.tipTapRightFourFinger],
            fourFingerTipTapRecognition: true
        ))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.34, y: 0.40),
            .init(id: 2, x: 0.42, y: 0.46),
            .init(id: 3, x: 0.50, y: 0.52),
            .init(id: 4, x: 0.58, y: 0.58),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.34, y: 0.40),
            .init(id: 2, x: 0.42, y: 0.46),
            .init(id: 3, x: 0.50, y: 0.52),
            .init(id: 4, x: 0.58, y: 0.58),
            .init(id: 5, x: 0.72, y: 0.30),
        ]))

        #expect(gesture == .tipTapRightFourFinger)
        #expect(recognizer.lastTipTapTouchDuration == 0)
    }

    @Test func recognizesSequentialFourFingerFixedTipTapOnlyForConfiguredGesture() {
        var recognizer = GestureRecognizer(configuration: .init(
            immediateTipTapRecognition: true,
            enabledTipTapGestures: [.tipTapRightFourFinger],
            fourFingerTipTapRecognition: true
        ))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
        ]))
        let second = recognizer.update(TouchFrame(time: 0.06, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.50, y: 0.50),
        ]))
        let third = recognizer.update(TouchFrame(time: 0.12, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.58, y: 0.52),
        ]))
        let fourth = recognizer.update(TouchFrame(time: 0.18, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.58, y: 0.52),
            .init(id: 4, x: 0.66, y: 0.54),
        ]))
        let gesture = recognizer.update(TouchFrame(time: 0.24, touches: [
            .init(id: 1, x: 0.42, y: 0.48),
            .init(id: 2, x: 0.50, y: 0.50),
            .init(id: 3, x: 0.58, y: 0.52),
            .init(id: 4, x: 0.66, y: 0.54),
            .init(id: 5, x: 0.74, y: 0.56),
        ]))

        #expect(second == nil)
        #expect(third == nil)
        #expect(fourth == nil)
        #expect(gesture == .tipTapRightFourFinger)
    }

    @Test func doesNotRecognizeFourFingerFixedTipTapWithoutConfiguration() {
        var recognizer = GestureRecognizer()
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.50, y: 0.49),
            .init(id: 3, x: 0.58, y: 0.53),
            .init(id: 4, x: 0.66, y: 0.57),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.42, y: 0.45),
            .init(id: 2, x: 0.50, y: 0.49),
            .init(id: 3, x: 0.58, y: 0.53),
            .init(id: 4, x: 0.66, y: 0.57),
            .init(id: 5, x: 0.74, y: 0.61),
        ]))

        #expect(gesture == nil)
    }

    @Test func doesNotRecognizeFourFingerFixedTipTapMiddle() {
        var recognizer = GestureRecognizer(configuration: .init(fourFingerTipTapRecognition: true))
        _ = recognizer.update(TouchFrame(time: 0.00, touches: [
            .init(id: 1, x: 0.34, y: 0.40),
            .init(id: 2, x: 0.44, y: 0.46),
            .init(id: 3, x: 0.54, y: 0.52),
            .init(id: 4, x: 0.64, y: 0.58),
        ]))
        _ = recognizer.update(TouchFrame(time: 0.08, touches: [
            .init(id: 1, x: 0.34, y: 0.40),
            .init(id: 2, x: 0.44, y: 0.46),
            .init(id: 3, x: 0.54, y: 0.52),
            .init(id: 4, x: 0.64, y: 0.58),
            .init(id: 5, x: 0.50, y: 0.30),
        ]))

        let gesture = recognizer.update(TouchFrame(time: 0.14, touches: [
            .init(id: 1, x: 0.34, y: 0.40),
            .init(id: 2, x: 0.44, y: 0.46),
            .init(id: 3, x: 0.54, y: 0.52),
            .init(id: 4, x: 0.64, y: 0.58),
        ]))

        #expect(gesture == nil)
    }

    @Test func doesNotTurnFiveFingerTapStartedTogetherIntoFourFingerTipTap() {
        var recognizer = GestureRecognizer(configuration: .init(
            immediateTipTapRecognition: true,
            enabledTipTapGestures: [.tipTapRightFourFinger],
            fourFingerTipTapRecognition: true
        ))
        _ = recognizer.update(spreadFrame(time: 0.00, count: 5, centerX: 0.50, centerY: 0.50, spacing: 0.04))

        let gesture = recognizer.update(TouchFrame(time: 0.12, touches: []))

        #expect(gesture == .fiveFingerTap)
    }

    @Test func doesNotTurnFiveFingerSwipeStartedTogetherIntoFourFingerTipTap() {
        var recognizer = GestureRecognizer(configuration: .init(
            immediateTipTapRecognition: true,
            enabledTipTapGestures: [.tipTapRightFourFinger],
            fourFingerTipTapRecognition: true
        ))
        _ = recognizer.update(spreadFrame(time: 0.00, count: 5, centerX: 0.50, centerY: 0.30, spacing: 0.04))

        let gesture = recognizer.update(spreadFrame(time: 0.12, count: 5, centerX: 0.50, centerY: 0.65, spacing: 0.04))

        #expect(gesture == .fiveFingerSwipeDown)
    }
}

private func twoFingerFrame(time: TimeInterval, x: Double, y: Double) -> TouchFrame {
    TouchFrame(time: time, touches: [
        .init(id: 1, x: x - 0.04, y: y),
        .init(id: 2, x: x + 0.04, y: y),
    ])
}

private func twoFingerRotationFrame(time: TimeInterval, angle: Double) -> TouchFrame {
    let radius = 0.10
    let dx = cos(angle) * radius
    let dy = -sin(angle) * radius
    return TouchFrame(time: time, touches: [
        .init(id: 1, x: 0.50 - dx, y: 0.50 - dy),
        .init(id: 2, x: 0.50 + dx, y: 0.50 + dy),
    ])
}

private func threeFingerFrame(time: TimeInterval, x: Double, y: Double) -> TouchFrame {
    TouchFrame(time: time, touches: [
        .init(id: 1, x: x - 0.06, y: y),
        .init(id: 2, x: x, y: y),
        .init(id: 3, x: x + 0.06, y: y),
    ])
}

private func magicMouseFrame(time: TimeInterval, count: Int, x: Double, y: Double) -> TouchFrame {
    let offset = Double(count - 1) / 2
    return TouchFrame(time: time, device: .magicMouse, touches: (0..<count).map {
        .init(id: $0 + 1, x: x + (Double($0) - offset) * 0.04, y: y)
    })
}

private func touchBarFrame(time: TimeInterval, count: Int, x: Double) -> TouchFrame {
    let offset = Double(count - 1) / 2
    return TouchFrame(time: time, device: .touchBar, touches: (0..<count).map {
        .init(id: $0 + 1, x: x + (Double($0) - offset) * 0.04, y: 0.50)
    })
}

private func spreadFrame(time: TimeInterval,
                         count: Int,
                         centerX: Double,
                         centerY: Double,
                         spacing: Double) -> TouchFrame {
    let offset = Double(count - 1) / 2
    return TouchFrame(time: time, touches: (0..<count).map {
        .init(id: $0 + 1, x: centerX + (Double($0) - offset) * spacing, y: centerY)
    })
}

private func pressFrame(time: TimeInterval,
                        count: Int,
                        pressure: Double,
                        centerX: Double = 0.50,
                        centerY: Double = 0.50) -> TouchFrame {
    let offset = Double(count - 1) / 2
    return TouchFrame(time: time, touches: (0..<count).map {
        .init(id: $0 + 1, x: centerX + (Double($0) - offset) * 0.08, y: centerY, pressure: pressure)
    })
}

private func circleFrames(clockwise: Bool, loops: Double = 1.0, step: TimeInterval = 0.05) -> [TouchFrame] {
    let radius = 0.18
    let centerX = 0.50
    let centerY = 0.50
    return (0...Int((loops * 6).rounded())).map { index in
        let angle = Double(index) * Double.pi / 3
        let signed = clockwise ? angle : -angle
        return TouchFrame(time: Double(index) * step, touches: [
            .init(id: 1, x: centerX + cos(signed) * radius, y: centerY + sin(signed) * radius),
        ])
    }
}
