import Foundation
import Testing
@testable import YubiGoCore

@Suite struct SiriRemoteRecognizerTests {
    @Test func recognizesButtonPressReleaseAndHold() {
        var recognizer = SiriRemoteRecognizer()

        let down = recognizer.button(.playPause, isPressed: true, time: 0.0)
        let earlyHold = recognizer.hold(.playPause, time: 0.30)
        let hold = recognizer.hold(.playPause, time: 0.55)
        let duplicateHold = recognizer.hold(.playPause, time: 0.80)
        let release = recognizer.button(.playPause, isPressed: false, time: 0.90)

        #expect(down == .siriRemotePlayPause)
        #expect(earlyHold == nil)
        #expect(hold == .siriRemotePlayPauseHold)
        #expect(duplicateHold == nil)
        #expect(release == .siriRemotePlayPauseRelease)
    }

    @Test func recognizesRemote2DirectionalButtons() {
        var recognizer = SiriRemoteRecognizer()

        let left = recognizer.button(.buttonLeft, isPressed: true, time: 0.0)
        let leftRelease = recognizer.button(.buttonLeft, isPressed: false, time: 0.1)
        let mute = recognizer.button(.mute, isPressed: true, time: 0.2)
        let muteHold = recognizer.hold(.mute, time: 0.8)

        #expect(left == .siriRemoteButtonLeft)
        #expect(leftRelease == .siriRemoteButtonLeftRelease)
        #expect(mute == .siriRemoteMute)
        #expect(muteHold == .siriRemoteMuteHold)
    }

    @Test func recognizesTouchpadSwipeAndRelease() {
        var recognizer = SiriRemoteRecognizer()

        #expect(recognizer.touch(x: 0.75, y: 0.50, isTouching: true, time: 0.00) == nil)
        let swipe = recognizer.touch(x: 0.20, y: 0.52, isTouching: true, time: 0.18)
        let release = recognizer.touch(x: 0.20, y: 0.52, isTouching: false, time: 0.22)

        #expect(swipe == .siriRemoteTouchpadSwipeLeft)
        #expect(release == .siriRemoteTouchpadSwipeLeftRelease)
    }

    @Test func recognizesTouchpadRegionTap() {
        var recognizer = SiriRemoteRecognizer()

        #expect(recognizer.touch(x: 0.50, y: 0.82, isTouching: true, time: 0.00) == nil)
        let tap = recognizer.touch(x: 0.51, y: 0.81, isTouching: false, time: 0.12)

        #expect(tap == .siriRemoteTouchpadTapBottom)
    }

    @Test func recognizesTouchpadRegionClickAndRelease() {
        var recognizer = SiriRemoteRecognizer()

        let click = recognizer.touchpadClick(x: 0.18, y: 0.50, isPressed: true, time: 0.00)
        let release = recognizer.touchpadClick(x: 0.18, y: 0.50, isPressed: false, time: 0.12)

        #expect(click == .siriRemoteTouchpadClickLeft)
        #expect(release == .siriRemoteTouchpadClickLeftRelease)
    }

    @Test func recognizesTouchpadRegionClickHold() {
        var recognizer = SiriRemoteRecognizer()

        _ = recognizer.touchpadClick(x: 0.82, y: 0.50, isPressed: true, time: 0.00)
        let early = recognizer.touchpadClickHold(time: 0.30)
        let hold = recognizer.touchpadClickHold(time: 0.55)
        let duplicate = recognizer.touchpadClickHold(time: 0.80)

        #expect(early == nil)
        #expect(hold == .siriRemoteTouchpadClickHoldRight)
        #expect(duplicate == nil)
    }
}
