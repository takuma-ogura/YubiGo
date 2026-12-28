import Foundation

public enum SiriRemoteButton: String, Hashable, Sendable {
    case volumeUp, volumeDown, siri, playPause, tvScreen, menu
    case touchpadClick
    case buttonLeft, buttonRight, buttonUp, buttonDown
    case power, mute
}

public struct SiriRemoteRecognizer: Sendable {
    public struct Configuration: Equatable, Sendable {
        public var holdDuration: TimeInterval
        public var swipeDistance: Double
        public var tapDuration: TimeInterval
        public var tapTravel: Double

        public init(holdDuration: TimeInterval = 0.50,
                    swipeDistance: Double = 0.40,
                    tapDuration: TimeInterval = 0.25,
                    tapTravel: Double = 0.18) {
            self.holdDuration = holdDuration
            self.swipeDistance = swipeDistance
            self.tapDuration = tapDuration
            self.tapTravel = tapTravel
        }
    }

    private struct TouchStart: Sendable {
        var x: Double
        var y: Double
        var time: TimeInterval
    }

    private var configuration: Configuration
    private var buttonDownTimes = [SiriRemoteButton: TimeInterval]()
    private var heldButtons = Set<SiriRemoteButton>()
    private var touchStart: TouchStart?
    private var lastTouchGesture: GestureKind?
    private var lastClickGesture: GestureKind?

    public init(configuration: Configuration = Configuration()) {
        self.configuration = configuration
    }

    public mutating func button(_ button: SiriRemoteButton, isPressed: Bool, time: TimeInterval) -> GestureKind? {
        if isPressed {
            buttonDownTimes[button] = time
            heldButtons.remove(button)
            return button.pressGesture
        }
        buttonDownTimes[button] = nil
        heldButtons.remove(button)
        return button.releaseGesture
    }

    public mutating func hold(_ button: SiriRemoteButton, time: TimeInterval) -> GestureKind? {
        guard let downTime = buttonDownTimes[button],
              time - downTime >= configuration.holdDuration,
              !heldButtons.contains(button) else { return nil }
        heldButtons.insert(button)
        return button.holdGesture
    }

    public mutating func touch(x: Double, y: Double, isTouching: Bool, time: TimeInterval) -> GestureKind? {
        if isTouching {
            if touchStart == nil {
                touchStart = TouchStart(x: x, y: y, time: time)
                lastTouchGesture = nil
                return nil
            }
            guard lastTouchGesture == nil, let start = touchStart else { return nil }
            let dx = x - start.x
            let dy = y - start.y
            guard max(abs(dx), abs(dy)) >= configuration.swipeDistance else { return nil }
            let gesture: GestureKind = abs(dx) > abs(dy)
                ? (dx < 0 ? .siriRemoteTouchpadSwipeLeft : .siriRemoteTouchpadSwipeRight)
                : (dy < 0 ? .siriRemoteTouchpadSwipeUp : .siriRemoteTouchpadSwipeDown)
            lastTouchGesture = gesture
            return gesture
        }

        defer {
            touchStart = nil
            lastTouchGesture = nil
        }
        if let gesture = lastTouchGesture?.siriRemoteReleaseGesture { return gesture }
        guard let start = touchStart,
              time - start.time <= configuration.tapDuration,
              max(abs(x - start.x), abs(y - start.y)) <= configuration.tapTravel else { return nil }
        return Self.touchpadTapGesture(x: start.x, y: start.y)
    }

    public mutating func touchpadClick(x: Double, y: Double, isPressed: Bool, time: TimeInterval) -> GestureKind? {
        if isPressed {
            let gesture = Self.touchpadClickGesture(x: x, y: y)
            lastClickGesture = gesture
            return button(.touchpadClick, isPressed: true, time: time).map { _ in gesture }
        }
        _ = button(.touchpadClick, isPressed: false, time: time)
        defer { lastClickGesture = nil }
        return lastClickGesture?.siriRemoteReleaseGesture ?? .siriRemoteTouchpadClickRelease
    }

    public mutating func touchpadClickHold(time: TimeInterval) -> GestureKind? {
        guard let generic = hold(.touchpadClick, time: time) else { return nil }
        return lastClickGesture?.siriRemoteHoldGesture ?? generic
    }

    private static func touchpadClickGesture(x: Double, y: Double) -> GestureKind {
        switch region(x: x, y: y) {
        case .left: .siriRemoteTouchpadClickLeft
        case .right: .siriRemoteTouchpadClickRight
        case .top: .siriRemoteTouchpadClickTop
        case .bottom: .siriRemoteTouchpadClickBottom
        case .center: .siriRemoteTouchpadClick
        }
    }

    private static func touchpadTapGesture(x: Double, y: Double) -> GestureKind {
        switch region(x: x, y: y) {
        case .left: .siriRemoteTouchpadTapLeft
        case .right: .siriRemoteTouchpadTapRight
        case .top: .siriRemoteTouchpadTapTop
        case .bottom: .siriRemoteTouchpadTapBottom
        case .center: .siriRemoteTouchpadTap
        }
    }

    private enum Region {
        case left, right, top, bottom, center
    }

    private static func region(x: Double, y: Double) -> Region {
        let dx = abs(x - 0.5)
        let dy = abs(y - 0.5)
        guard max(dx, dy) >= 0.25 else { return .center }
        if dx >= dy { return x < 0.5 ? .left : .right }
        return y < 0.5 ? .top : .bottom
    }
}

private extension SiriRemoteButton {
    var pressGesture: GestureKind {
        switch self {
        case .volumeUp: .siriRemoteVolumeUp
        case .volumeDown: .siriRemoteVolumeDown
        case .siri: .siriRemoteSiri
        case .playPause: .siriRemotePlayPause
        case .tvScreen: .siriRemoteTVScreen
        case .menu: .siriRemoteMenu
        case .touchpadClick: .siriRemoteTouchpadClick
        case .buttonLeft: .siriRemoteButtonLeft
        case .buttonRight: .siriRemoteButtonRight
        case .buttonUp: .siriRemoteButtonUp
        case .buttonDown: .siriRemoteButtonDown
        case .power: .siriRemotePower
        case .mute: .siriRemoteMute
        }
    }

    var releaseGesture: GestureKind {
        pressGesture.siriRemoteReleaseGesture ?? pressGesture
    }

    var holdGesture: GestureKind? {
        switch self {
        case .volumeUp: .siriRemoteVolumeUpHold
        case .volumeDown: .siriRemoteVolumeDownHold
        case .siri: .siriRemoteSiriHold
        case .playPause: .siriRemotePlayPauseHold
        case .tvScreen: .siriRemoteTVScreenHold
        case .menu: .siriRemoteMenuHold
        case .touchpadClick: .siriRemoteTouchpadClickHold
        case .buttonLeft: .siriRemoteButtonLeftHold
        case .buttonRight: .siriRemoteButtonRightHold
        case .buttonUp: .siriRemoteButtonUpHold
        case .buttonDown: .siriRemoteButtonDownHold
        case .power: .siriRemotePowerHold
        case .mute: .siriRemoteMuteHold
        }
    }
}

private extension GestureKind {
    var siriRemoteReleaseGesture: GestureKind? {
        switch self {
        case .siriRemoteVolumeUp: .siriRemoteVolumeUpRelease
        case .siriRemoteVolumeDown: .siriRemoteVolumeDownRelease
        case .siriRemoteSiri: .siriRemoteSiriRelease
        case .siriRemotePlayPause: .siriRemotePlayPauseRelease
        case .siriRemoteTVScreen: .siriRemoteTVScreenRelease
        case .siriRemoteMenu: .siriRemoteMenuRelease
        case .siriRemoteTouchpadClick: .siriRemoteTouchpadClickRelease
        case .siriRemoteTouchpadSwipeLeft: .siriRemoteTouchpadSwipeLeftRelease
        case .siriRemoteTouchpadSwipeRight: .siriRemoteTouchpadSwipeRightRelease
        case .siriRemoteTouchpadSwipeUp: .siriRemoteTouchpadSwipeUpRelease
        case .siriRemoteTouchpadSwipeDown: .siriRemoteTouchpadSwipeDownRelease
        case .siriRemoteTouchpadTap: .siriRemoteTouchpadTapRelease
        case .siriRemoteTouchpadClickLeft: .siriRemoteTouchpadClickLeftRelease
        case .siriRemoteTouchpadClickRight: .siriRemoteTouchpadClickRightRelease
        case .siriRemoteTouchpadClickTop: .siriRemoteTouchpadClickTopRelease
        case .siriRemoteTouchpadClickBottom: .siriRemoteTouchpadClickBottomRelease
        case .siriRemoteTouchpadTapLeft: .siriRemoteTouchpadTapLeftRelease
        case .siriRemoteTouchpadTapRight: .siriRemoteTouchpadTapRightRelease
        case .siriRemoteTouchpadTapTop: .siriRemoteTouchpadTapTopRelease
        case .siriRemoteTouchpadTapBottom: .siriRemoteTouchpadTapBottomRelease
        case .siriRemoteButtonLeft: .siriRemoteButtonLeftRelease
        case .siriRemoteButtonRight: .siriRemoteButtonRightRelease
        case .siriRemoteButtonUp: .siriRemoteButtonUpRelease
        case .siriRemoteButtonDown: .siriRemoteButtonDownRelease
        case .siriRemotePower: .siriRemotePowerRelease
        case .siriRemoteMute: .siriRemoteMuteRelease
        default: nil
        }
    }

    var siriRemoteHoldGesture: GestureKind? {
        switch self {
        case .siriRemoteTouchpadClickLeft: .siriRemoteTouchpadClickHoldLeft
        case .siriRemoteTouchpadClickRight: .siriRemoteTouchpadClickHoldRight
        case .siriRemoteTouchpadClickTop: .siriRemoteTouchpadClickHoldTop
        case .siriRemoteTouchpadClickBottom: .siriRemoteTouchpadClickHoldBottom
        default: nil
        }
    }
}
