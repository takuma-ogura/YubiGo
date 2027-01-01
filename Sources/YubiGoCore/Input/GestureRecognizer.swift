import Foundation
import CoreGraphics

public struct TouchPoint: Equatable, Sendable {
    public var id: Int
    public var x: Double
    public var y: Double
    public var pressure: Double
    var isContact = true
    var isPalm = false

    public init(id: Int, x: Double, y: Double, pressure: Double = 0) {
        self.id = id
        self.x = x
        self.y = y
        self.pressure = pressure
    }
}

public enum TouchDeviceKind: String, Codable, Hashable, Sendable {
    case trackpad
    case magicMouse
    case touchBar
}

public struct TouchFrame: Equatable, Sendable {
    public var time: TimeInterval
    public var device: TouchDeviceKind
    public var touches: [TouchPoint]
    public var scrollDeltaY: Double
    var typingActive = false
    var trackpadButtonPressed: Bool? = nil

    public init(time: TimeInterval,
                device: TouchDeviceKind = .trackpad,
                touches: [TouchPoint],
                scrollDeltaY: Double = 0) {
        self.time = time
        self.device = device
        self.touches = touches
        self.scrollDeltaY = scrollDeltaY
    }
}

public struct FingerReleaseRule: Equatable, Sendable {
    public var firstTouchFingerCount: Int
    public var releasedFingerCount: Int

    public init(firstTouchFingerCount: Int, releasedFingerCount: Int) {
        self.firstTouchFingerCount = firstTouchFingerCount
        self.releasedFingerCount = releasedFingerCount
    }
}

public struct GestureRecognizer: Sendable {
    private static let tipTapBounceInterval: TimeInterval = 0.08
    private static let tipTapAnchorMovementTolerance = 0.09
    private static let tipTapPeakAnchorMovementTolerance = 0.05
    private static let tipTapTappedFingerMovementTolerance = 0.09
    private static let tipTapMinimumSameContactGap: TimeInterval = 0.016
    private static let tipTapRapidSequenceWindow: TimeInterval = 0.35
    private static let tipTapRapidPeakWindow: TimeInterval = 0.04
    private static let tipTapRapidMovementTolerance = 0.015
    private static let tipTapRegripInterval: TimeInterval = 0.048
    private static let tipTapOneFingerSideGap = 0.04
    private static let tipTapSideGap = 0.02
    private static let pressureClickThreshold = 0.50
    private static let pressureForceThreshold = 0.80
    private static let clickSwipeMovementThreshold = 0.07
    private static let recentTwoFingerAnchorDuration: TimeInterval = 0.55

    public struct Configuration: Equatable, Sendable {
        public var longTouchDuration: TimeInterval
        public var longTouchDurations: [Int: TimeInterval]
        public var circleCompletion: Double
        public var drawingTemplates: [DrawingTemplate]
        public var drawingMinimumScore: Double
        public var firstTouchThenReleaseRules: [FingerReleaseRule]
        public var customTapSequences: [[Int]]
        public var immediateTipTapRecognition: Bool
        public var enabledTipTapGestures: Set<GestureKind>?
        public var enabledGestures: Set<GestureKind>?
        public var earlyTipTapGestures: Set<GestureKind>
        public var fourFingerTipTapRecognition: Bool

        public init(longTouchDuration: TimeInterval = 0.50,
            longTouchDurations: [Int: TimeInterval] = [:],
                    circleCompletion: Double = 0.90,
                    drawingTemplates: [DrawingTemplate] = [],
                    drawingMinimumScore: Double = 0.70,
                    firstTouchThenReleaseRules: [FingerReleaseRule] = [],
                    customTapSequences: [[Int]] = [],
                    immediateTipTapRecognition: Bool = false,
                    enabledTipTapGestures: Set<GestureKind>? = nil,
            enabledGestures: Set<GestureKind>? = nil,
            earlyTipTapGestures: Set<GestureKind> = [],
                    fourFingerTipTapRecognition: Bool = false) {
            self.longTouchDuration = min(max(longTouchDuration, 0.10), 5.0)
            self.longTouchDurations = longTouchDurations.mapValues { min(max($0, 0.10), 5.0) }
            self.circleCompletion = min(max(circleCompletion, 0.50), 20.0)
            self.drawingTemplates = drawingTemplates
            self.drawingMinimumScore = min(max(drawingMinimumScore, 0.10), 1.0)
            self.firstTouchThenReleaseRules = firstTouchThenReleaseRules
            self.customTapSequences = customTapSequences
            self.immediateTipTapRecognition = immediateTipTapRecognition
            self.enabledTipTapGestures = enabledTipTapGestures
            self.enabledGestures = enabledGestures
            self.earlyTipTapGestures = earlyTipTapGestures
            self.fourFingerTipTapRecognition = fourFingerTipTapRecognition
        }
    }

    private struct TapMemory: Sendable {
        var count: Int
        var time: TimeInterval
        var center: (x: Double, y: Double)
    }

    private struct TipTapMemory: Sendable {
        var gesture: GestureKind
        var time: TimeInterval
        var contactSamples: Int
        var immediate: Bool
    }

    private var configuration: Configuration
    static let maximumTapDuration: TimeInterval = 0.25
    private var start: TouchFrame?
    private var swipeStart: TouchFrame?
    private var rejectSingleTap = false
    private var rejectTipTap = false
    private var tipTapPeak: TouchFrame?
    private var lastSingleFingerAnchor: TouchFrame?
    private var lastTwoFingerAnchor: TouchFrame?
    private var remainingFinger: (since: TimeInterval, frame: TouchFrame)?
    private var tipTapPeakInvalid = false
    private var tipTapAwaitingContact = false
    private var tipTapContactIDs = Set<Int>()
    private var tipTapContactSamples = 0
    private var tipTapContactStartTime: TimeInterval?
    private var tipTapRapidInvalid = false
    private var lastTipTapContactIDs = Set<Int>()
    private var lastTipTapContactEndTime: TimeInterval?
    private var lastTipTapAnchorID: Int?
    private var recentTwoFingerAnchor: TouchFrame?
    private var recentTwoFingerTipTap: GestureKind?
    private var lastTap: TapMemory?
    private var lastTipTap: TipTapMemory?
    private var path: [TouchPoint] = []
    private var centerPath: [(x: Double, y: Double)] = []
    private var customSequencePositions: [Int] = []
    private var suppressTapUntilLift = false
    private var immediateTipTapActive = false
    private var suppressReleaseUntilLift = false
    private var pressRecognized = false
    private var fired = false
    private var releaseGestureOnLift = false
    private var nextCircleCompletion: Double
    private var nextContinuousEdgeTravel = 0.18
    public private(set) var lastDrawingName: String?
    public private(set) var lastFirstTouchFingerCount: Int?
    public private(set) var lastReleasedFingerCount: Int?
    public private(set) var lastCustomTapSequence: [Int]?
    public private(set) var lastTipTapTouchDuration: TimeInterval?

    public init(configuration: Configuration = Configuration()) {
        self.configuration = configuration
        self.nextCircleCompletion = configuration.circleCompletion
    }

    mutating func reset() {
        self = Self(configuration: configuration)
    }

    public mutating func update(_ frame: TouchFrame) -> GestureKind? {
        if let scroll = magicMouseScroll(frame) {
            return scroll
        }

        if frame.device == .trackpad {
            // 入力中や手のひらの接触は途中で判定が外れるため、全指を離すまで覚えておく。
            if frame.typingActive || frame.touches.contains(where: \.isPalm) { rejectTipTap = true }
            if rejectTipTap || frame.touches.count > 1 { rejectSingleTap = true }
            updateSwipeStart(frame)
        }
        updateRecentTwoFingerAnchor(with: frame)
        if start == nil, let tipTap = recognizeRecentTwoFingerTipTap(in: frame) {
            guard frame.isFullyInContact else { return nil }
            start = frame
            tipTapPeak = nil
            tipTapContactIDs = Set(frame.touches.map(\.id))
            tipTapContactSamples = 1
            tipTapContactStartTime = frame.time
            suppressTapUntilLift = true
            lastTipTapTouchDuration = 0
            return recordTipTap(tipTap, at: frame)
        }

        if frame.touches.isEmpty {
            let result: GestureKind? =
                if pressRecognized, let start {
                    releaseGesture(after: start.touches.count)
                } else {
                    if suppressTapUntilLift || suppressReleaseUntilLift {
                        nil
                    } else if let drawing = recognizeCustomDrawing() {
                        drawing
                    } else if fired || releaseGestureOnLift, let start {
                        releaseGesture(after: start.touches.count)
                    } else {
                        finalReleaseGesture(at: frame.time)
                    }
                }
            // 全離指後の再利用は、直前に確定した同じ側の固定 TipTap の反復だけに限る。
            if frame.device == .trackpad, start != nil {
                recentTwoFingerTipTap = lastTipTap?.gesture
                if recentTwoFingerTipTap == nil { recentTwoFingerAnchor = nil }
            }
            start = nil
            rejectSingleTap = false
            rejectTipTap = false
            tipTapPeak = nil
            lastSingleFingerAnchor = nil
            lastTwoFingerAnchor = nil
            remainingFinger = nil
            tipTapPeakInvalid = false
            tipTapAwaitingContact = false
            tipTapContactIDs = []
            tipTapContactSamples = 0
            tipTapContactStartTime = nil
            tipTapRapidInvalid = false
            lastTipTapContactIDs = []
            lastTipTapContactEndTime = nil
            lastTipTapAnchorID = nil
            lastTipTap = nil
            path = []
            centerPath = []
            customSequencePositions = []
            suppressTapUntilLift = false
            immediateTipTapActive = false
            suppressReleaseUntilLift = false
            pressRecognized = false
            fired = false
            releaseGestureOnLift = false
            nextCircleCompletion = configuration.circleCompletion
            nextContinuousEdgeTravel = 0.18
            return result
        }

        regripRemainingFinger(in: frame)
        if start == nil {
            start = frame
            tipTapAwaitingContact = !frame.isFullyInContact
            lastSingleFingerAnchor = frame.touches.count == 1 ? frame : nil
            lastTwoFingerAnchor = frame.touches.count == 2 ? frame : nil
            lastDrawingName = nil
            lastCustomTapSequence = nil
            lastTipTapTouchDuration = nil
            path = frame.touches.count == 1 ? frame.touches : []
            centerPath = [frame.center]
        } else if frame.touches.count == 1, start?.touches.count == 1, let point = frame.touches.first {
            path.append(point)
            centerPath.append(frame.center)
            if tipTapPeak == nil {
                lastSingleFingerAnchor = frame
            }
        } else if frame.touches.count == 2, start?.touches.count == 2, tipTapPeak == nil, !pressRecognized {
            centerPath.append(frame.center)
            if frame.isFullyInContact { tipTapAwaitingContact = false }
            if configuration.enabledTipTapGestures?.isEmpty != true {
                lastTwoFingerAnchor = frame
            }
        } else {
            centerPath.append(frame.center)
            followAnchorWhileAwaitingContact(in: frame)
        }
        guard let start else { return nil }

        if let peak = tipTapPeak, frame.touches.count == peak.touches.count {
            let ids = Set(frame.touches.map(\.id))
            let rapidCandidate =
                !configuration.earlyTipTapGestures.isEmpty
                && start.touches.count == 1
                && peak.touches.count == 2
            let idTransitionAllowed =
                ids == tipTapContactIDs
                || (rapidCandidate
                    && tipTapContactIDs.contains(0)
                    && lastSingleFingerAnchor?.touches.first.map { ids.contains($0.id) } == true)
            let stable =
                rapidCandidate
                && idTransitionAllowed
                && rapidTipTapSamplesAreStable(from: peak, to: frame)
            if ids == tipTapContactIDs || stable {
                tipTapContactSamples = min(tipTapContactSamples + 1, 3)
            }
            if rapidCandidate && !stable {
                tipTapRapidInvalid = true
            }
        }
        if !pressRecognized,
            !tipTapPeakInvalid,
            let peak = tipTapPeak,
            frame.touches.count == peak.touches.count
        {
            updateTipTapPeakValidity(peak: peak, current: frame)
        }

        if !pressRecognized, let tipTap = recognizeRapidTipTap(from: start, to: frame) {
            lastTipTapTouchDuration = frame.time - (tipTapContactStartTime ?? frame.time)
            if let result = recordTipTap(tipTap, at: frame, immediate: true) {
                self.start = lastSingleFingerAnchor ?? start
                tipTapPeak = nil
                tipTapPeakInvalid = false
                suppressTapUntilLift = true
                immediateTipTapActive = true
                return result
            }
        }

        if suppressTapUntilLift, immediateTipTapActive {
            guard frame.touches.count > start.touches.count else {
                immediateTipTapActive = false
                tipTapPeak = nil
                lastTipTapContactEndTime = frame.time
                return nil
            }
            return nil
        }

        if suppressTapUntilLift, frame.touches.count < start.touches.count {
            return nil
        }

        let pressureSuppressesTipTap = shouldSuppressTipTapForPressure(from: start, to: frame)

        if !pressRecognized,
           let peak = tipTapPeak,
           peak.touches.count == start.touches.count + 1,
           canTrackTipTap(anchorCount: peak.touches.count),
           frame.touches.count == peak.touches.count + 1,
           !shouldSuppressTipTapForPressure(from: peak, to: frame) {
            let anchor = peak.touches.count == 2 ? lastTwoFingerAnchor ?? peak : peak
            self.start = anchor
            beginTipTapPeak(frame)
            if let tipTap = recognizeImmediateTipTap(anchor: anchor, peak: frame) {
                return tipTap
            }
            return nil
        }

        if !pressRecognized,
           !pressureSuppressesTipTap,
           !tipTapAwaitingContact,
           let peak = tipTapPeak,
           frame.touches.count == peak.touches.count,
            frame.time - peak.time > 0.35
        {
            self.start = frame
            tipTapPeak = nil
            tipTapPeakInvalid = false
            suppressTapUntilLift = true
            return nil
        }

        if !pressRecognized,
           !pressureSuppressesTipTap,
           tipTapPeak == nil || (tipTapAwaitingContact && frame.isFullyInContact),
           canTrackTipTap(anchorCount: start.touches.count),
           frame.touches.count == start.touches.count + 1 {
            let anchor = start.touches.count == 2 ? lastTwoFingerAnchor ?? start : start
            beginTipTapPeak(frame)
            if let tipTap = recognizeImmediateTipTap(anchor: anchor, peak: frame) {
                return tipTap
            }
            return nil
        }

        if !pressRecognized,
           !pressureSuppressesTipTap,
           let tipTap = recognizePendingTipTap(from: start, to: frame) {
            self.start = frame
            tipTapPeak = nil
            suppressTapUntilLift = true
            return recordTipTap(tipTap, at: frame)
        }

        guard !fired else { return nil }
        guard let result = recognize(from: start, to: frame) else { return nil }
        if result.isTipTap {
            self.start = frame
            tipTapPeak = nil
            tipTapPeakInvalid = false
            suppressTapUntilLift = true
            return recordTipTap(result, at: frame)
        } else if result.isTouchStart {
            self.start = frame
        } else if result.isPress {
            pressRecognized = true
            suppressReleaseUntilLift = true
            if frame.touches.count == 3 {
                self.start = frame
                tipTapPeak = nil
                centerPath = [frame.center]
            }
        } else if result.isCircle || result.isContinuousEdgeSwipe {
            releaseGestureOnLift = true
            fired = false
        } else if result == .firstTouchThenRelease {
            fired = true
        } else {
            fired = true
        }
        return result
    }

    // TipTap にならなかった2本の接触から1本が残り、そこへ指が足されたら、残った指を固定指として数え直す。
    // 1本になった時点では start を変えない。離指やロングタッチの判定を変えず、跳ね返りも除くため。
    private mutating func regripRemainingFinger(in frame: TouchFrame) {
        guard frame.device == .trackpad, !pressRecognized, start?.touches.count == 2,
              isTipTapEnabled(.tipTapLeft) || isTipTapEnabled(.tipTapRight) else {
            remainingFinger = nil
            return
        }
        if frame.touches.count == 1, frame.isFullyInContact {
            remainingFinger = (remainingFinger?.since ?? frame.time, frame)
            return
        }
        if frame.touches.count == 2, let remaining = remainingFinger,
           frame.time - remaining.since >= Self.tipTapRegripInterval {
            start = remaining.frame
            lastSingleFingerAnchor = remaining.frame
            lastTwoFingerAnchor = nil
            tipTapPeak = nil
            tipTapPeakInvalid = false
            tipTapAwaitingContact = false
        }
        remainingFinger = nil
    }

    private mutating func beginTipTapPeak(_ frame: TouchFrame) {
        tipTapPeak = frame
        // 着地途中の非接触サンプルでは確定せず、全指が触れたフレームから数え直す。
        tipTapAwaitingContact = !frame.isFullyInContact
        tipTapPeakInvalid = tipTapAwaitingContact
        tipTapContactIDs = Set(frame.touches.map(\.id))
        tipTapContactSamples = 1
        tipTapContactStartTime = frame.time
        tipTapRapidInvalid = false
    }

    // 接触を待つ間に固定指が動いても、古い位置と比べて左右や固定指を取り違えない。
    private mutating func followAnchorWhileAwaitingContact(in frame: TouchFrame) {
        guard tipTapAwaitingContact, tipTapPeak != nil, let start, start.touches.count <= 2 else { return }
        let previous = (start.touches.count == 1 ? lastSingleFingerAnchor : lastTwoFingerAnchor) ?? start
        var anchor = frame
        anchor.touches.removeAll { !$0.isContact }
        // 追加の指が先に接触しても固定指とみなさないよう、数ではなくIDで照合する。
        guard Set(anchor.touches.map(\.id)) == Set(previous.touches.map(\.id)) else { return }
        if start.touches.count == 1 { lastSingleFingerAnchor = anchor } else { lastTwoFingerAnchor = anchor }
    }

    private func rapidTipTapSamplesAreStable(from peak: TouchFrame, to current: TouchFrame) -> Bool {
        guard peak.touches.count == 2, current.touches.count == 2 else { return false }
        let direct = max(
            peak.touches[0].distance(to: current.touches[0]),
            peak.touches[1].distance(to: current.touches[1]))
        let swapped = max(
            peak.touches[0].distance(to: current.touches[1]),
            peak.touches[1].distance(to: current.touches[0]))
        return min(direct, swapped) <= Self.tipTapRapidMovementTolerance
    }

    private func recognizeRapidTipTap(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        guard configuration.immediateTipTapRecognition,
            first.touches.count == 1,
            current.touches.count == 2,
            let peak = tipTapPeak,
            peak.touches.count == 2,
            !tipTapPeakInvalid,
            !tipTapRapidInvalid,
            tipTapContactSamples >= 3,
            current.time - peak.time <= Self.tipTapRapidPeakWindow,
            let anchor = lastSingleFingerAnchor,
            let anchorPoint = anchor.touches.first,
            anchorPoint.id == lastTipTapAnchorID,
            tipTapContactIDs.contains(anchorPoint.id),
            current.touches.contains(where: { $0.id == anchorPoint.id }),
            let currentAnchor = current.touches.min(by: { anchorPoint.distance(to: $0) < anchorPoint.distance(to: $1) }),
            let lastTipTap,
            let lastRelease = lastTipTapContactEndTime,
            current.time > lastRelease,
            current.time - lastRelease <= Self.tipTapRapidSequenceWindow,
            let tipTap = recognizeTipTap(anchor: anchor.touches, peak: peak.touches),
            tipTap == lastTipTap.gesture,
            configuration.earlyTipTapGestures.contains(tipTap),
            isTipTapEnabled(tipTap),
            anchorPoint.distance(to: currentAnchor) <= Self.tipTapRapidMovementTolerance
        else { return nil }
        return tipTap
    }

    private mutating func recordTipTap(_ gesture: GestureKind, at frame: TouchFrame, immediate: Bool = false) -> GestureKind? {
        guard !rejectTipTap else { return nil }
        let memory = TipTapMemory(
            gesture: gesture,
            time: frame.time,
            contactSamples: max(tipTapContactSamples, 1),
            immediate: immediate)
        let sameContact = tipTapContactIDs == lastTipTapContactIDs
        let contactGap = tipTapContactStartTime.flatMap { startTime in
            lastTipTapContactEndTime.map { startTime - $0 }
        }
        let shortUnconfirmedTap =
            frame.time - (lastTipTap?.time ?? frame.time) <= Self.tipTapBounceInterval
            && !memory.immediate
            && !(lastTipTap?.immediate ?? false)
            && memory.contactSamples < 2
        let rapidSameContact = sameContact && (contactGap ?? 0) < Self.tipTapMinimumSameContactGap
        if let lastTipTap,
            lastTipTap.gesture == gesture,
            shortUnconfirmedTap || rapidSameContact
        {
            return nil
        }
        self.lastTipTap = memory
        lastTipTapContactIDs = tipTapContactIDs
        lastTipTapContactEndTime = frame.time
        let anchorID = lastSingleFingerAnchor?.touches.first?.id
        lastTipTapAnchorID = anchorID.flatMap { tipTapContactIDs.contains($0) ? $0 : nil }
        return gesture
    }

    var tipTapCandidate: (gesture: GestureKind, time: TimeInterval)? {
        guard !rejectTipTap, let peak = tipTapPeak, peak.device == .trackpad, !tipTapPeakInvalid,
              !pressRecognized, let start else { return nil }
        let anchor = switch start.touches.count {
        case 1: lastSingleFingerAnchor ?? start
        case 2: lastTwoFingerAnchor ?? start
        default: start
        }
        guard let gesture = recognizeTipTap(anchor: anchor.touches, peak: peak.touches),
              isTipTapEnabled(gesture) else { return nil }
        return (gesture, peak.time)
    }

    private func canTrackTipTap(anchorCount: Int) -> Bool {
        guard configuration.enabledTipTapGestures?.isEmpty != true else { return false }
        return (1...3).contains(anchorCount) || (anchorCount == 4 && configuration.fourFingerTipTapRecognition)
    }

    private func isTipTapEnabled(_ gesture: GestureKind) -> Bool {
        configuration.enabledTipTapGestures?.contains(gesture) ?? true
    }

    private func isOneFingerPressureGestureEnabled(_ gesture: GestureKind, device: TouchDeviceKind) -> Bool {
        guard let enabled = configuration.enabledGestures else { return true }
        if device == .magicMouse, gesture == .magicMouseOneFingerMiddleClick {
            return enabled.contains(gesture)
        }
        if configuration.enabledTipTapGestures?.contains(.tipTapRight) == true
            || configuration.enabledTipTapGestures?.contains(.tipTapLeft) == true
        {
            return enabled.contains(gesture)
        }
        return true
    }

    private func shouldIgnoreUnboundTwoFingerPressure(_ gesture: GestureKind, frame: TouchFrame) -> Bool {
        guard frame.touches.count == 2,
            isTwoFingerPressure(gesture),
            let enabled = configuration.enabledGestures,
            configuration.enabledTipTapGestures?.isEmpty != true
        else { return false }
        return
            !(enabled.contains(gesture)
            || (gesture == .twoFingerClickBothFingersSame && enabled.contains(.twoFingerClick)))
    }

    private func isTwoFingerPressure(_ gesture: GestureKind) -> Bool {
        switch gesture {
        case .twoFingerClick, .twoFingerForceClick, .twoFingerClickLeftFingerHarder,
            .twoFingerClickRightFingerHarder, .twoFingerClickBothFingersSame,
            .twoFingerForceClickLeftFingerHarder, .twoFingerForceClickRightFingerHarder:
            true
        default:
            false
        }
    }

    private mutating func updateTipTapPeakValidity(peak: TouchFrame, current: TouchFrame) {
        guard !tipTapPeakInvalid,
            let anchor = lastSingleFingerAnchor,
            anchor.touches.count == 1,
            let anchorPoint = anchor.touches.first,
            let currentAnchor = current.touches.min(by: { anchorPoint.distance(to: $0) < anchorPoint.distance(to: $1) })
        else { return }
        if anchorPoint.distance(to: currentAnchor) > Self.tipTapPeakAnchorMovementTolerance {
            tipTapPeakInvalid = true
            return
        }
        guard let initialTap = tappedPoint(anchor: anchor.touches, peak: peak.touches),
            let currentTap = tappedPoint(anchor: anchor.touches, peak: current.touches)
        else { return }
        // 2本が同じ向きに動いた短いスクロールも、離指時にタブ移動へ変換しない。
        if peak.device == .trackpad, peak.touches.count == 2,
           let initialAnchor = peak.touches.min(by: { anchorPoint.distance(to: $0) < anchorPoint.distance(to: $1) }) {
            let dx = currentAnchor.x - initialAnchor.x, dy = currentAnchor.y - initialAnchor.y
            let tx = currentTap.x - initialTap.x, ty = currentTap.y - initialTap.y
            let threshold = Self.tipTapRapidMovementTolerance
            if (dx.sign == tx.sign && min(abs(dx), abs(tx)) > threshold)
                || (dy.sign == ty.sign && min(abs(dy), abs(ty)) > threshold) {
                tipTapPeakInvalid = true
                return
            }
        }
        tipTapPeakInvalid = initialTap.distance(to: currentTap) > Self.tipTapTappedFingerMovementTolerance
    }

    private func isThreeFingerPressureCandidate(_ frame: TouchFrame) -> Bool {
        frame.touches.count == 3 && frame.maxPressure >= Self.pressureClickThreshold
    }

    private func shouldSuppressTipTapForPressure(from start: TouchFrame, to frame: TouchFrame) -> Bool {
        guard isThreeFingerPressureCandidate(frame) else { return false }
        let anchor = start.touches.count == 2 ? lastTwoFingerAnchor ?? start : start
        guard anchor.touches.count == 2,
            let tipTap = recognizeTipTap(anchor: anchor.touches, peak: frame.touches),
              isTipTapEnabled(tipTap),
              isTwoFingerSideTipTap(tipTap) else { return true }
        return false
    }

    private func isTwoFingerSideTipTap(_ gesture: GestureKind) -> Bool {
        gesture == .tipTapLeftTwoFinger || gesture == .tipTapRightTwoFinger
    }

    private mutating func updateRecentTwoFingerAnchor(with frame: TouchFrame) {
        if let anchor = recentTwoFingerAnchor,
           frame.time - anchor.time > Self.recentTwoFingerAnchorDuration {
            recentTwoFingerAnchor = nil
        }
        if frame.touches.count == 2, frame.device != .trackpad || lastTipTap == nil {
            recentTwoFingerAnchor = frame
        }
    }

    private func recognizeRecentTwoFingerTipTap(in frame: TouchFrame) -> GestureKind? {
        guard frame.touches.count == 3,
              let anchor = recentTwoFingerAnchor,
              anchor.device == frame.device,
              frame.time - anchor.time <= Self.recentTwoFingerAnchorDuration,
              let tipTap = recognizeTipTap(anchor: anchor.touches, peak: frame.touches),
              isTipTapEnabled(tipTap),
              isTwoFingerSideTipTap(tipTap),
              frame.device != .trackpad || recentTwoFingerTipTap == tipTap else { return nil }
        return tipTap
    }

    private mutating func recognizeImmediateTipTap(anchor: TouchFrame, peak: TouchFrame) -> GestureKind? {
        // スワイプの着地途中では、追加の指を即時 TipTap として確定しない。
        if anchor.device == .trackpad, (2...3).contains(anchor.touches.count),
           let start, peak.time - start.time < Self.tipTapRapidPeakWindow,
           let gestures = configuration.enabledGestures,
           !gestures.isDisjoint(with: [.threeFingerSwipeUp, .threeFingerSwipeDown,
                                        .threeFingerSwipeLeft, .threeFingerSwipeRight,
                                        .fourFingerSwipeUp, .fourFingerSwipeDown,
                                        .fourFingerSwipeLeft, .fourFingerSwipeRight]) {
            tipTapPeakInvalid = true
            tipTapAwaitingContact = false
            return nil
        }
        guard !tipTapAwaitingContact,
              configuration.immediateTipTapRecognition,
              anchor.touches.count >= 2,
              canTrackTipTap(anchorCount: anchor.touches.count),
              let tipTap = recognizeTipTap(anchor: anchor.touches, peak: peak.touches),
              isTipTapEnabled(tipTap)
        else { return nil }
        start = anchor
        tipTapPeak = nil
        tipTapPeakInvalid = false
        suppressTapUntilLift = true
        immediateTipTapActive = true
        lastTipTapTouchDuration = 0
        return recordTipTap(tipTap, at: peak, immediate: true)
    }

    private mutating func recognizePendingTipTap(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        if let peak = tipTapPeak, current.touches.count == first.touches.count {
            defer {
                tipTapPeak = nil
                tipTapAwaitingContact = !current.isFullyInContact
            }
            let anchor =
                if first.touches.count == 1 {
                    lastSingleFingerAnchor ?? first
                } else if first.touches.count == 2 {
                    lastTwoFingerAnchor ?? first
                } else {
                    first
                }
            guard !tipTapPeakInvalid,
                current.time - peak.time <= 0.35,
                anchorsStable(from: anchor.touches, to: current.touches),
                let tipTap = recognizeTipTap(anchor: anchor.touches, peak: peak.touches),
                  isTipTapEnabled(tipTap) else { return nil }
            lastTipTapTouchDuration = current.time - peak.time
            return tipTap
        }

        guard !tipTapAwaitingContact,
              first.touches.count == 2, current.touches.count == 1, current.time - first.time <= 0.35,
              let tipTap = oneFingerTipTapRelease(from: first.touches, to: current.touches),
              isTipTapEnabled(tipTap)
        else { return nil }
        lastTipTapTouchDuration = current.time - first.time
        return tipTap
    }

    private mutating func finalReleaseGesture(at time: TimeInterval) -> GestureKind? {
        if let start, start.touches.count == 4, !customSequencePositions.isEmpty {
            let released = TouchFrame(time: time, device: start.device, touches: [])
            if let sequence = recognizeCustomSequence(from: start, to: released) {
                return sequence
            }
            return nil
        }
        return releaseGesture(at: time)
    }

    private mutating func releaseGesture(at time: TimeInterval) -> GestureKind? {
        guard let start else { return nil }
        guard time - start.time <= Self.maximumTapDuration else { return releaseGesture(after: start.touches.count) }
        guard !didMoveSinceStart() else { return nil }
        let result: GestureKind?
        switch start.touches.count {
        case 1:
            if start.device == .trackpad {
                // 実測8ms周期の2周期以下、または実接触が1サンプルだけなら履歴にも入れない。
                guard !rejectSingleTap, time > start.time + 0.016,
                      path.lazy.filter({ $0.isContact && $0.pressure > 0 }).prefix(2).count == 2
                else { return nil }
            }
            result = oneFingerTapOrDoubleTap(time: time, point: start.touches[0])
        case 2: result = tapOrDoubleTap(count: 2, time: time, center: start.center)
        case 3: result = tapOrDoubleTap(count: 3, time: time, center: start.center)
        case 4: result = tapOrDoubleTap(count: 4, time: time, center: start.center)
        case 5: result = .fiveFingerTap
        default: result = nil
        }
        return result
    }

    private func didMoveSinceStart() -> Bool {
        guard let start = centerPath.first else { return false }
        return centerPath.dropFirst().contains { distance(start, $0) > 0.04 }
    }

    // 指が増減したり入れ替わったりしたら重心を取り直す。TipTap のアンカーとは独立。
    private mutating func updateSwipeStart(_ frame: TouchFrame) {
        guard (3...4).contains(frame.touches.count),
              frame.touches.allSatisfy({ $0.isContact && !$0.isPalm }) else {
            swipeStart = nil
            return
        }
        let ids = Set(frame.touches.map(\.id))
        guard ids.count == frame.touches.count else { swipeStart = nil; return }
        if let swipeStart, swipeStart.touches.count == ids.count,
           swipeStart.touches.allSatisfy({ ids.contains($0.id) }) { return }
        swipeStart = frame
    }

    private func trackpadSwipe(to current: TouchFrame) -> GestureKind? {
        guard let swipeStart, current.time > swipeStart.time,
              current.time - swipeStart.time <= 0.35 else { return nil }
        let dx = current.center.x - swipeStart.center.x
        let dy = current.center.y - swipeStart.center.y
        let travel = abs(dx) > abs(dy) ? dx : dy
        guard abs(travel) >= 0.18 else { return nil }
        for point in current.touches {
            guard let old = swipeStart.touches.first(where: { $0.id == point.id }) else { return nil }
            let delta = abs(dx) > abs(dy) ? point.x - old.x : point.y - old.y
            // 全指がタップの許容移動幅を超え、同じ向きに動いた場合だけ認める。
            guard delta.sign == travel.sign, abs(delta) > 0.04 else { return nil }
        }
        return swipeGesture(count: current.touches.count, dx: dx, dy: dy)
    }

    private mutating func recognize(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        let elapsed = current.time - first.time
        if elapsed == 0 {
            if let touchTop = magicMouseTouchTop(first) {
                return touchTop
            }
            return switch first.touches.count {
            case 1: .oneFingerTouchStart
            case 2: .twoFingerTouchStart
            case 3: .threeFingerTouchStart
            case 4: .fourFingerTouchStart
            case 5: .fiveFingerTouchStart
            case 11...: .wholeHandTap
            default: nil
            }
        }

        if !pressRecognized, !suppressTapUntilLift, swipeStart?.time != first.time,
           let gesture = trackpadSwipe(to: current), configuration.enabledGestures?.contains(gesture) != false {
            return gesture
        }

        let pressureSuppressesTipTap = shouldSuppressTipTapForPressure(from: first, to: current)
        let tipTapAnchor =
            if first.touches.count == 1 {
                lastSingleFingerAnchor ?? first
            } else if first.touches.count == 2 {
                lastTwoFingerAnchor ?? first
            } else {
                first
            }

        if !pressureSuppressesTipTap,
            !tipTapPeakInvalid,
           let peak = tipTapPeak,
           current.touches.count == first.touches.count,
           elapsed <= 0.35,
            anchorsStable(from: tipTapAnchor.touches, to: current.touches),
            let tipTap = recognizeTipTap(anchor: tipTapAnchor.touches, peak: peak.touches),
           isTipTapEnabled(tipTap) {
            return tipTap
        }

        if !pressureSuppressesTipTap,
           let tipSwipe = recognizeTipSwipe(from: first, to: current) {
            return tipSwipe
        }

        if !pressureSuppressesTipTap,
           isAwaitingTipTapRelease(from: first, to: current) {
            return nil
        }

        if let clickSwipe = recognizeClickSwipe(from: first, to: current) {
            return clickSwipe
        }

        if let clickHold = recognizeClickHold(from: first, to: current, elapsed: elapsed) {
            return clickHold
        }

        if let click = recognizePressureClick(in: current) {
            return click
        }

        if let circle = recognizeCircle(at: current.time) {
            return circle
        }

        if let release = configuredFirstTouchThenRelease(from: first, to: current) {
            return release
        }

        if let custom = recognizeCustomSequence(from: first, to: current) {
            return custom
        }

        if first.touches.count >= 5, current.touches.count < first.touches.count {
            lastFirstTouchFingerCount = first.touches.count
            lastReleasedFingerCount = first.touches.count - current.touches.count
            return .firstTouchThenRelease
        }

        if let drawing = recognizeDrawing(from: first) {
            return drawing
        }

        if current.touches.count == first.touches.count,
            elapsed >= longTouchDuration(for: first.touches.count),
           distance(first.center, current.center) <= 0.04 {
            return switch first.touches.count {
            case 1: .oneFingerLongTouch
            case 2: .twoFingerLongTouch
            case 3: .threeFingerLongTouch
            case 4: .fourFingerLongTouch
            case 5: .fiveFingerLongTouch
            default: nil
            }
        }

        if let movement = recognizeHeldMovement(from: first, to: current, elapsed: elapsed) {
            return movement
        }

        if (2...5).contains(first.touches.count),
           first.touches.count == current.touches.count,
           elapsed <= 0.35 {
            if let touchBar = recognizeTouchBarSwipe(from: first, to: current) {
                return touchBar
            }
            if let rotate = recognizeRotation(from: first, to: current) { return rotate }
            if let pinch = recognizePinch(from: first, to: current) { return pinch }
            let dx = current.center.x - first.center.x
            let dy = current.center.y - first.center.y
            guard max(abs(dx), abs(dy)) >= 0.18 else { return nil }
            if let triangle = recognizeTriangleSwipe(count: first.touches.count, dx: dx, dy: dy) { return triangle }
            if first.touches.count == 2,
               let edge = recognizeTwoFingerEdgeSwipe(from: first, dx: dx, dy: dy) {
                return edge
            }
            if let edge = recognizeContinuousEdgeSwipe(from: first, dx: dx, dy: dy) { return edge }
            if first.device == .trackpad, (3...4).contains(first.touches.count) {
                return trackpadSwipe(to: current)
            }
            return swipeGesture(count: first.touches.count, dx: dx, dy: dy)
        }

        if first.touches.count == 1, current.touches.count == 1, elapsed <= 0.35 {
            if let touchBar = recognizeTouchBarSwipe(from: first, to: current) {
                return touchBar
            }
            let dx = current.center.x - first.center.x
            let dy = current.center.y - first.center.y
            guard max(abs(dx), abs(dy)) >= 0.18 else { return nil }
            if first.device == .magicMouse {
                return swipeGesture(count: 1, dx: dx, dy: dy)
            }
            return recognizeContinuousEdgeSwipe(from: first, dx: dx, dy: dy)
        }

        if !tipTapAwaitingContact, first.touches.count == 2, current.touches.count == 1, elapsed <= 0.20 {
            guard let tipTap = oneFingerTipTapRelease(from: first.touches, to: current.touches),
                  isTipTapEnabled(tipTap) else { return nil }
            return tipTap
        }

        return nil
    }

    private func longTouchDuration(for fingerCount: Int) -> TimeInterval {
        configuration.longTouchDurations[fingerCount] ?? configuration.longTouchDuration
    }

    private mutating func configuredFirstTouchThenRelease(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        let released = first.touches.count - current.touches.count
        guard released > 0,
              configuration.firstTouchThenReleaseRules.contains(where: {
                  $0.firstTouchFingerCount == first.touches.count && $0.releasedFingerCount == released
              }) else { return nil }
        lastFirstTouchFingerCount = first.touches.count
        lastReleasedFingerCount = released
        return .firstTouchThenRelease
    }

    private func isAwaitingTipTapRelease(from first: TouchFrame, to current: TouchFrame) -> Bool {
        guard let peak = tipTapPeak,
              canTrackTipTap(anchorCount: first.touches.count),
              peak.touches.count == first.touches.count + 1,
              current.touches.count == peak.touches.count,
              tipTapAwaitingContact || current.time - peak.time <= 0.35 else {
            return false
        }
        return true
    }

    private func recognizeTouchBarSwipe(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        guard first.device == .touchBar, (1...4).contains(first.touches.count) else { return nil }
        let dx = current.center.x - first.center.x
        let dy = current.center.y - first.center.y
        guard abs(dx) >= 0.18, abs(dx) > abs(dy) else { return nil }
        return switch (first.touches.count, dx < 0) {
        case (1, true): .touchBarOneFingerSwipeLeft
        case (1, false): .touchBarOneFingerSwipeRight
        case (2, true): .touchBarTwoFingerSwipeLeft
        case (2, false): .touchBarTwoFingerSwipeRight
        case (3, true): .touchBarThreeFingerSwipeLeft
        case (3, false): .touchBarThreeFingerSwipeRight
        case (4, true): .touchBarFourFingerSwipeLeft
        case (4, false): .touchBarFourFingerSwipeRight
        default: nil
        }
    }

    private mutating func recognizeCustomSequence(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        guard first.touches.count == 4, current.touches.count < first.touches.count else { return nil }
        recordCustomSequenceRelease(from: first, to: current)
        if current.touches.count > 0 {
            return nil
        }
        lastCustomTapSequence = customSequencePositions
        if configuration.customTapSequences.isEmpty {
            return customSequencePositions.count == 4 ? .customTapSequence : nil
        }
        return configuration.customTapSequences.contains(customSequencePositions) ? .customTapSequence : nil
    }

    private mutating func recordCustomSequenceRelease(from first: TouchFrame, to current: TouchFrame) {
        let currentIDs = Set(current.touches.map(\.id))
        let released = first.touches
            .sorted { $0.x < $1.x }
            .enumerated()
            .filter { !currentIDs.contains($0.element.id) }
            .map { $0.offset + 1 }
        for position in released where !customSequencePositions.contains(position) {
            customSequencePositions.append(position)
        }
    }

    private func recognizeDrawing(from first: TouchFrame) -> GestureKind? {
        guard (3...5).contains(first.touches.count), centerPath.count >= 3 else { return nil }
        let direct = distance(centerPath[0], centerPath[centerPath.count - 1])
        let travelled = zip(centerPath, centerPath.dropFirst()).reduce(0) { $0 + distance($1.0, $1.1) }
        guard travelled >= 0.30, travelled > direct * 1.25 else { return nil }
        return switch first.touches.count {
        case 3: .threeFingerDrawing
        case 4: .fourFingerDrawing
        case 5: .fiveFingerDrawing
        default: nil
        }
    }

    private mutating func recognizeCustomDrawing() -> GestureKind? {
        guard !configuration.drawingTemplates.isEmpty else { return nil }
        let points = path.count >= 2
            ? path.map { CGPoint(x: $0.x, y: $0.y) }
            : centerPath.map { CGPoint(x: $0.x, y: $0.y) }
        guard let match = DrawingRecognizer(templates: configuration.drawingTemplates)
            .recognize(points, minimumScore: configuration.drawingMinimumScore) else { return nil }
        lastDrawingName = match.name
        return .customDrawing
    }

    private func recognizeHeldMovement(from first: TouchFrame, to current: TouchFrame, elapsed: TimeInterval) -> GestureKind? {
        guard first.touches.count == current.touches.count, elapsed > 0.35 else { return nil }
        let dx = current.center.x - first.center.x
        let dy = current.center.y - first.center.y
        guard max(abs(dx), abs(dy)) >= 0.18 else { return nil }
        if first.touches.count == 3 { return .threeFingerDragging }
        if first.touches.count == 5 { return .fiveFingerTouchMove }
        return nil
    }

    private func releaseGesture(after count: Int) -> GestureKind? {
        switch count {
        case 1: .releaseLastFingerAfterOneFinger
        case 2: .releaseLastFingerAfterTwoFingers
        case 3: .releaseLastFingerAfterThreeFingers
        case 4: .releaseLastFingerAfterFourFingers
        case 5: .releaseLastFingerAfterFiveFingers
        default: nil
        }
    }

    private mutating func oneFingerTapOrDoubleTap(time: TimeInterval, point: TouchPoint) -> GestureKind? {
        if let lastTap,
           lastTap.count == 1,
           time - lastTap.time <= 0.35,
           distance(lastTap.center, (point.x, point.y)) <= 0.12 {
            self.lastTap = TapMemory(count: 1, time: time, center: (point.x, point.y))
            if start?.device == .magicMouse { return magicMouseOneFingerTap(at: point) }
            return .oneFingerDoubleTap
        }
        lastTap = TapMemory(count: 1, time: time, center: (point.x, point.y))
        return start?.device == .magicMouse ? magicMouseOneFingerTap(at: point) : oneFingerTap(at: point) ?? .oneFingerTap
    }

    private mutating func tapOrDoubleTap(count: Int, time: TimeInterval, center: (x: Double, y: Double)) -> GestureKind? {
        defer { lastTap = TapMemory(count: count, time: time, center: center) }
        if let lastTap,
           lastTap.count == count,
           time - lastTap.time <= 0.35,
           distance(lastTap.center, center) <= 0.12 {
            return switch count {
            case 2: .twoFingerDoubleTap
            case 3: .threeFingerDoubleTap
            case 4: .fourFingerDoubleTap
            default: nil
            }
        }
        if count == 3 {
            if center.y < 0.33 { return .threeFingerTapTop }
            if center.y > 0.67 { return .threeFingerTapBottom }
        }
        return switch count {
        case 2: .twoFingerTap
        case 3: .threeFingerTap
        case 4: .fourFingerTap
        default: nil
        }
    }

    private func recognizeTipTap(anchor: [TouchPoint], peak: [TouchPoint]) -> GestureKind? {
        guard peak.count == anchor.count + 1, let tapped = tappedPoint(anchor: anchor, peak: peak) else { return nil }
        let xs = anchor.map(\.x)
        guard let minX = xs.min(), let maxX = xs.max() else { return nil }
        switch anchor.count {
        case 1:
            return oneFingerTipTap(anchor: anchor[0], tapped: tapped)
        case 2:
            if tapped.x < minX - Self.tipTapSideGap { return .tipTapLeftTwoFinger }
            if tapped.x > maxX + Self.tipTapSideGap { return .tipTapRightTwoFinger }
            return .tipTapMiddle
        case 3:
            if tapped.x < minX - Self.tipTapSideGap { return .tipTapLeftThreeFinger }
            if tapped.x > maxX + Self.tipTapSideGap { return .tipTapRightThreeFinger }
            return nil
        case 4:
            guard configuration.fourFingerTipTapRecognition else { return nil }
            if tapped.x < minX - Self.tipTapSideGap { return .tipTapLeftFourFinger }
            if tapped.x > maxX + Self.tipTapSideGap { return .tipTapRightFourFinger }
            return nil
        default:
            return nil
        }
    }

    private func oneFingerTipTap(anchor: TouchPoint, tapped: TouchPoint) -> GestureKind? {
        // 追加の指が触れる前から押し込んでいた場合は、短いドラッグでもタップにしない。
        guard lastSingleFingerAnchor?.trackpadButtonPressed != true else { return nil }
        let dx = tapped.x - anchor.x
        guard abs(dx) >= Self.tipTapOneFingerSideGap else { return nil }
        return dx > 0 ? .tipTapRight : .tipTapLeft
    }

    private func recognizeTipSwipe(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        if first.touches.count == 2, current.touches.count == 3, let peak = tipTapPeak {
            guard !tipTapAwaitingContact else { return nil }
            return recognizeTwoFingerFixedTipSwipe(anchor: first.touches, peak: peak.touches, current: current.touches)
        }

        guard first.touches.count == 2, current.touches.count == 2 else { return nil }
        let start = first.touches.sorted { $0.x < $1.x }
        guard let left = current.touches.first(where: { $0.id == start[0].id }),
              let right = current.touches.first(where: { $0.id == start[1].id }),
              right.distance(to: start[1]) <= 0.06 else { return nil }
        let dx = left.x - start[0].x
        let dy = left.y - start[0].y
        guard max(abs(dx), abs(dy)) >= 0.12 else { return nil }
        if abs(dx) > abs(dy) { return dx > 0 ? .tipSwipeLeftFingerRight : .tipSwipeLeftFingerLeft }
        return dy > 0 ? .tipSwipeLeftFingerDown : .tipSwipeLeftFingerUp
    }

    private func recognizeTwoFingerFixedTipSwipe(anchor: [TouchPoint], peak: [TouchPoint], current: [TouchPoint]) -> GestureKind? {
        let anchorIDs = Set(anchor.map(\.id))
        guard let start = peak.first(where: { !anchorIDs.contains($0.id) }),
              let end = current.first(where: { $0.id == start.id }),
              anchor.allSatisfy({ anchor in current.first(where: { $0.id == anchor.id })?.distance(to: anchor) ?? 1 <= 0.06 })
        else { return nil }
        let fixedLeft = anchor.map(\.x).min() ?? start.x
        guard start.x < fixedLeft - 0.04 else { return nil }
        let dx = end.x - start.x
        let dy = end.y - start.y
        guard max(abs(dx), abs(dy)) >= 0.12 else { return nil }
        if abs(dx) > abs(dy) { return dx > 0 ? .tipSwipeLeftFingerRight : .tipSwipeLeftFingerLeft }
        return dy > 0 ? .tipSwipeLeftFingerDown : .tipSwipeLeftFingerUp
    }

    private mutating func recognizeCircle(at time: TimeInterval) -> GestureKind? {
        guard path.count >= 7 else { return nil }
        let centerX = path.reduce(0) { $0 + $1.x } / Double(path.count)
        let centerY = path.reduce(0) { $0 + $1.y } / Double(path.count)
        let angles = path.map { atan2($0.y - centerY, $0.x - centerX) }
        let total = zip(angles, angles.dropFirst()).reduce(0.0) { sum, pair in
            var delta = pair.1 - pair.0
            if delta > .pi { delta -= 2 * .pi }
            if delta < -.pi { delta += 2 * .pi }
            return sum + delta
        }
        let turns = abs(total) / (.pi * 2)
        guard turns >= nextCircleCompletion else { return nil }
        if configuration.circleCompletion <= 1.0,
           nextCircleCompletion == configuration.circleCompletion,
           let start,
           time - start.time > 2.5 {
            return nil
        }
        nextCircleCompletion += 1.0
        return total > 0 ? .oneFingerCircleClockwise : .oneFingerCircleCounterClockwise
    }

    private func tappedPoint(anchor: [TouchPoint], peak: [TouchPoint]) -> TouchPoint? {
        guard peak.count == anchor.count + 1 else { return nil }
        var best: (index: Int, score: Double)?
        for index in peak.indices {
            let score = anchorMatchScore(anchor: anchor, peak: peak, excludingIndex: index)
            if best == nil || score < best!.score {
                best = (index, score)
            }
        }
        guard let best,
              best.score <= Self.tipTapAnchorMovementTolerance * Double(anchor.count)
        else { return nil }
        return peak[best.index]
    }

    private func anchorMatchScore(anchor: [TouchPoint], peak: [TouchPoint], excludingIndex tappedIndex: Int) -> Double {
        let remaining = peak.indices
            .filter { $0 != tappedIndex }
            .map { peak[$0] }
        return bestAnchorMatchScore(anchor: anchor, candidates: remaining)
    }

    private func bestAnchorMatchScore(anchor: [TouchPoint], candidates: [TouchPoint]) -> Double {
        guard anchor.count == candidates.count else { return .infinity }
        guard let first = anchor.first else { return 0 }
        var best = Double.infinity
        for index in candidates.indices {
            var rest = candidates
            let candidate = rest.remove(at: index)
            let score = first.distance(to: candidate) +
                bestAnchorMatchScore(anchor: Array(anchor.dropFirst()), candidates: rest)
            best = min(best, score)
        }
        return best
    }

    private func anchorsStable(from anchor: [TouchPoint], to current: [TouchPoint]) -> Bool {
        bestAnchorMatchScore(anchor: anchor, candidates: current) <=
            Self.tipTapAnchorMovementTolerance * Double(anchor.count)
    }

    private func oneFingerTipTapRelease(from first: [TouchPoint], to current: [TouchPoint]) -> GestureKind? {
        guard first.count == 2, current.count == 1, let remaining = current.first else { return nil }
        let sorted = first.sorted { $0.distance(to: remaining) < $1.distance(to: remaining) }
        guard let fixed = sorted.first,
              fixed.distance(to: remaining) <= Self.tipTapAnchorMovementTolerance,
              let lifted = sorted.dropFirst().first else { return nil }
        // 同時に置いた2本の離指順だけで前後のタブを選ばない。
        guard let gesture = oneFingerTipTap(anchor: fixed, tapped: lifted),
              !configuration.earlyTipTapGestures.contains(gesture) else { return nil }
        return gesture
    }

    private func oneFingerTap(at point: TouchPoint) -> GestureKind? {
        let left = point.x < 0.33
        let right = point.x > 0.67
        let top = point.y < 0.33
        let bottom = point.y > 0.67

        return switch (left, right, top, bottom) {
        case (true, _, true, _): .oneFingerTapUpperLeft
        case (_, true, true, _): .oneFingerTapUpperRight
        case (true, _, _, true): .oneFingerTapBottomLeft
        case (_, true, _, true): .oneFingerTapBottomRight
        case (true, _, false, false): .oneFingerTapLeftSideMiddle
        case (_, true, false, false): .oneFingerTapRightSideMiddle
        case (_, _, true, _): .oneFingerTapTop
        case (_, _, _, true): .oneFingerTapBottom
        default: nil
        }
    }

    private func magicMouseTouchTop(_ frame: TouchFrame) -> GestureKind? {
        guard frame.device == .magicMouse, frame.center.y < 0.33 else { return nil }
        return switch frame.touches.count {
        case 1: .magicMouseOneFingerTouchTop
        case 2: .magicMouseTwoFingerTouchTop
        case 3: .magicMouseThreeFingerTouchTop
        default: nil
        }
    }

    private func magicMouseOneFingerTap(at point: TouchPoint) -> GestureKind {
        if point.y < 0.33, point.x >= 0.33, point.x <= 0.67 { return .magicMouseOneFingerTapAboveApple }
        if point.x < 0.33 { return .magicMouseOneFingerTapLeft }
        if point.x > 0.67 { return .magicMouseOneFingerTapRight }
        if point.x >= 0.40, point.x <= 0.60 { return .magicMouseOneFingerTapMiddle }
        return .oneFingerTap
    }

    private func magicMouseScroll(_ frame: TouchFrame) -> GestureKind? {
        guard frame.device == .magicMouse, frame.touches.isEmpty, frame.scrollDeltaY != 0 else { return nil }
        return frame.scrollDeltaY > 0 ? .magicMouseScrollUp : .magicMouseScrollDown
    }

    private func recognizePressureClick(in frame: TouchFrame) -> GestureKind? {
        guard !pressRecognized else { return nil }
        guard frame.maxPressure >= Self.pressureClickThreshold else { return nil }

        let gesture: GestureKind?
        switch frame.touches.count {
        case 1:
            guard let point = frame.touches.first else { return nil }
            if frame.device == .trackpad {
                guard !rejectSingleTap, !frame.typingActive, point.isContact, !point.isPalm else { return nil }
            }
            if frame.device == .magicMouse, frame.maxPressure < Self.pressureForceThreshold, (0.40...0.60).contains(point.x) {
                gesture = .magicMouseOneFingerMiddleClick
                break
            }
            if frame.maxPressure >= Self.pressureForceThreshold {
                gesture = cornerForceClick(at: point) ?? .singleFingerForceClick
                break
            }
            if frame.device == .trackpad, frame.trackpadButtonPressed == false {
                gesture = nil
                break
            }
            gesture = cornerClick(at: point)
        case 2:
            gesture =
                pressureSplit(frame, force: frame.maxPressure >= Self.pressureForceThreshold)
                ?? (frame.maxPressure >= Self.pressureForceThreshold ? .twoFingerForceClick : .twoFingerClick)
        case 3:
            gesture =
                pressureSplit(frame, force: frame.maxPressure >= Self.pressureForceThreshold)
                ?? (frame.maxPressure >= Self.pressureForceThreshold ? .threeFingerForceClick : .threeFingerClick)
        case 4:
            gesture = frame.maxPressure >= Self.pressureForceThreshold ? .fourFingerForceClick : .fourFingerClick
        case 5:
            gesture = frame.maxPressure >= Self.pressureForceThreshold ? .fiveFingerForceClick : .fiveFingerClick
        default:
            gesture = nil
        }
        guard let gesture else { return nil }
        if shouldIgnoreUnboundTwoFingerPressure(gesture, frame: frame) { return nil }
        if frame.touches.count == 1, !isOneFingerPressureGestureEnabled(gesture, device: frame.device) {
            return nil
        }
        return gesture
    }

    private func recognizeClickHold(from first: TouchFrame, to current: TouchFrame, elapsed: TimeInterval) -> GestureKind? {
        guard !pressRecognized,
              first.touches.count == current.touches.count,
              elapsed >= 0.50,
              current.maxPressure >= Self.pressureClickThreshold,
              current.maxPressure < Self.pressureForceThreshold,
              distance(first.center, current.center) <= 0.04 else { return nil }
        return switch current.touches.count {
        case 3: .threeFingerClickHold
        case 4: .fourFingerClickHold
        default: nil
        }
    }

    private func recognizeClickSwipe(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        guard pressRecognized, first.touches.count == 3, current.touches.count == 3 else { return nil }
        let dx = current.center.x - first.center.x
        let dy = current.center.y - first.center.y
        guard max(abs(dx), abs(dy)) >= Self.clickSwipeMovementThreshold else { return nil }
        if abs(dx) > abs(dy) { return dx < 0 ? .threeFingerClickSwipeLeft : .threeFingerClickSwipeRight }
        return (first.device == .trackpad ? dy < 0 : dy > 0) ? .threeFingerClickSwipeUp : .threeFingerClickSwipeDown
    }

    private func pressureSplit(_ frame: TouchFrame, force: Bool) -> GestureKind? {
        let touches = frame.touches.sorted { $0.x < $1.x }
        guard let hardest = touches.max(by: { $0.pressure < $1.pressure }),
              let softest = touches.min(by: { $0.pressure < $1.pressure }) else {
            return nil
        }
        let difference = hardest.pressure - softest.pressure
        if touches.count == 2, !force, difference <= 0.05 { return .twoFingerClickBothFingersSame }
        guard difference >= 0.18 else { return nil }

        if touches.count == 2 {
            let leftHarder = hardest.id == touches[0].id
            if force { return leftHarder ? .twoFingerForceClickLeftFingerHarder : .twoFingerForceClickRightFingerHarder }
            return leftHarder ? .twoFingerClickLeftFingerHarder : .twoFingerClickRightFingerHarder
        }
        if touches.count == 3 {
            guard let index = touches.firstIndex(where: { $0.id == hardest.id }) else { return nil }
            if force {
                return [.threeFingerForceClickLeftFingerHarder, .threeFingerForceClickMiddleFingerHarder, .threeFingerForceClickRightFingerHarder][index]
            }
            return [.threeFingerClickLeftFingerHarder, .threeFingerClickMiddleFingerHarder, .threeFingerClickRightFingerHarder][index]
        }
        return nil
    }

    private func cornerClick(at point: TouchPoint) -> GestureKind? {
        switch (point.x < 0.20, point.x > 0.80, point.y < 0.20, point.y > 0.80) {
        case (true, _, true, _): .cornerClickTopLeft
        case (_, true, true, _): .cornerClickTopRight
        case (true, _, _, true): .cornerClickBottomLeft
        case (_, true, _, true): .cornerClickBottomRight
        default: nil
        }
    }

    private func cornerForceClick(at point: TouchPoint) -> GestureKind? {
        switch (point.x < 0.20, point.x > 0.80, point.y < 0.20, point.y > 0.80) {
        case (true, _, true, _): .cornerForceClickTopLeft
        case (_, true, true, _): .cornerForceClickTopRight
        case (true, _, _, true): .cornerForceClickBottomLeft
        case (_, true, _, true): .cornerForceClickBottomRight
        default: nil
        }
    }

    private func recognizePinch(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        let delta = current.spread - first.spread
        guard abs(delta) >= 0.07 else { return nil }
        return switch first.touches.count {
        case 2: delta < 0 ? .twoFingerPinchIn : .twoFingerPinchOut
        case 3: delta < 0 ? .threeFingerPinchIn : .threeFingerPinchOut
        case 4: delta < 0 ? .fourFingerPinchIn : .fourFingerPinchOut
        case 5: delta < 0 ? .fiveFingerPinchIn : .fiveFingerPinchOut
        default: nil
        }
    }

    private func recognizeRotation(from first: TouchFrame, to current: TouchFrame) -> GestureKind? {
        guard first.touches.count == 2, current.touches.count == 2,
              abs(current.spread - first.spread) < 0.04 else { return nil }
        let delta = normalizedAngle(current.angle - first.angle)
        guard abs(delta) >= 0.45 else { return nil }
        return (first.device == .trackpad ? delta < 0 : delta > 0) ? .rotateLeft : .rotateRight
    }

    private func recognizeTwoFingerEdgeSwipe(from first: TouchFrame, dx: Double, dy: Double) -> GestureKind? {
        let edge = 0.08
        if first.center.x < edge, dx > 0 { return .twoFingerSwipeFromLeftEdge }
        if first.center.x > 1 - edge, dx < 0 { return .twoFingerSwipeFromRightEdge }
        if first.center.y < edge, dy > 0 { return .twoFingerSwipeFromTopEdge }
        if first.center.y > 1 - edge, dy < 0 { return .twoFingerSwipeFromBottomEdge }
        return nil
    }

    private mutating func recognizeContinuousEdgeSwipe(from first: TouchFrame, dx: Double, dy: Double) -> GestureKind? {
        let travel = max(abs(dx), abs(dy))
        guard travel >= nextContinuousEdgeTravel else { return nil }
        let edge = 0.08
        let count = first.touches.count
        let horizontal = abs(dx) > abs(dy)
        let result: GestureKind? = switch (count, horizontal, first.center.x < edge, first.center.x > 1 - edge, first.center.y < edge, first.center.y > 1 - edge, dx < 0, dy < 0) {
        case (1, false, true, _, _, _, _, true): .oneFingerSwipeUpOnLeftEdge
        case (1, false, true, _, _, _, _, false): .oneFingerSwipeDownOnLeftEdge
        case (1, false, _, true, _, _, _, true): .oneFingerSwipeUpOnRightEdge
        case (1, false, _, true, _, _, _, false): .oneFingerSwipeDownOnRightEdge
        case (1, true, _, _, true, _, true, _): .oneFingerSwipeLeftOnTopEdge
        case (1, true, _, _, true, _, false, _): .oneFingerSwipeRightOnTopEdge
        case (1, true, _, _, _, true, true, _): .oneFingerSwipeLeftOnBottomEdge
        case (1, true, _, _, _, true, false, _): .oneFingerSwipeRightOnBottomEdge
        case (2, false, true, _, _, _, _, true): .twoFingerSwipeUpOnLeftEdge
        case (2, false, true, _, _, _, _, false): .twoFingerSwipeDownOnLeftEdge
        case (2, false, _, true, _, _, _, true): .twoFingerSwipeUpOnRightEdge
        case (2, false, _, true, _, _, _, false): .twoFingerSwipeDownOnRightEdge
        case (2, true, _, _, true, _, true, _): .twoFingerSwipeLeftOnTopEdge
        case (2, true, _, _, true, _, false, _): .twoFingerSwipeRightOnTopEdge
        case (2, true, _, _, _, true, true, _): .twoFingerSwipeLeftOnBottomEdge
        case (2, true, _, _, _, true, false, _): .twoFingerSwipeRightOnBottomEdge
        default: nil
        }
        if result != nil { nextContinuousEdgeTravel += 0.18 }
        return result
    }

    private func recognizeTriangleSwipe(count: Int, dx: Double, dy: Double) -> GestureKind? {
        guard count == 3, abs(dx) >= 0.16, abs(dy) >= 0.16 else { return nil }
        return switch (dx < 0, dy < 0) {
        case (true, true): .triangleSwipeTopLeftCorner
        case (false, true): .triangleSwipeTopRightCorner
        case (true, false): .triangleSwipeBottomLeftCorner
        case (false, false): .triangleSwipeBottomRightCorner
        }
    }

    private func swipeGesture(count: Int, dx: Double, dy: Double) -> GestureKind? {
        return switch (count, abs(dx) > abs(dy), dx < 0, dy < 0) {
        case (1, true, true, _): .oneFingerSwipeLeft
        case (1, true, false, _): .oneFingerSwipeRight
        case (1, false, _, true): .oneFingerSwipeUp
        case (1, false, _, false): .oneFingerSwipeDown
        case (2, true, true, _): .twoFingerSwipeLeft
        case (2, true, false, _): .twoFingerSwipeRight
        case (2, false, _, true): .twoFingerSwipeUp
        case (2, false, _, false): .twoFingerSwipeDown
        case (3, true, true, _): .threeFingerSwipeLeft
        case (3, true, false, _): .threeFingerSwipeRight
        case (3, false, _, true): .threeFingerSwipeUp
        case (3, false, _, false): .threeFingerSwipeDown
        case (4, true, true, _): .fourFingerSwipeLeft
        case (4, true, false, _): .fourFingerSwipeRight
        case (4, false, _, true): .fourFingerSwipeUp
        case (4, false, _, false): .fourFingerSwipeDown
        case (5, true, true, _): .fiveFingerSwipeLeft
        case (5, true, false, _): .fiveFingerSwipeRight
        case (5, false, _, true): .fiveFingerSwipeUp
        case (5, false, _, false): .fiveFingerSwipeDown
        default: nil
        }
    }
}

private extension GestureKind {
    var isPress: Bool {
        switch self {
        case .singleFingerForceClick,
             .cornerClickBottomLeft, .cornerClickBottomRight, .cornerClickTopLeft, .cornerClickTopRight,
             .cornerForceClickTopLeft, .cornerForceClickTopRight, .cornerForceClickBottomLeft, .cornerForceClickBottomRight,
             .twoFingerClick, .twoFingerForceClick,
             .twoFingerClickLeftFingerHarder, .twoFingerClickRightFingerHarder, .twoFingerClickBothFingersSame,
             .twoFingerForceClickLeftFingerHarder, .twoFingerForceClickRightFingerHarder,
             .threeFingerClick, .threeFingerForceClick,
             .threeFingerClickLeftFingerHarder, .threeFingerClickMiddleFingerHarder, .threeFingerClickRightFingerHarder,
             .threeFingerForceClickLeftFingerHarder, .threeFingerForceClickMiddleFingerHarder, .threeFingerForceClickRightFingerHarder,
             .fourFingerClick, .fourFingerForceClick,
             .fiveFingerClick, .fiveFingerForceClick:
            true
        default:
            false
        }
    }

    var isTouchStart: Bool {
        switch self {
        case .oneFingerTouchStart, .twoFingerTouchStart, .threeFingerTouchStart, .fourFingerTouchStart, .fiveFingerTouchStart,
             .magicMouseOneFingerTouchTop, .magicMouseTwoFingerTouchTop, .magicMouseThreeFingerTouchTop:
            true
        default:
            false
        }
    }

    var isTipTap: Bool {
        switch self {
        case .tipTapRight, .tipTapLeft, .tipTapRightTwoFinger, .tipTapLeftTwoFinger,
             .tipTapMiddle, .tipTapLeftThreeFinger, .tipTapRightThreeFinger,
             .tipTapLeftFourFinger, .tipTapRightFourFinger:
            true
        default:
            false
        }
    }

    var isCircle: Bool {
        switch self {
        case .oneFingerCircleClockwise, .oneFingerCircleCounterClockwise:
            true
        default:
            false
        }
    }

    var isContinuousEdgeSwipe: Bool {
        switch self {
        case .oneFingerSwipeUpOnLeftEdge, .oneFingerSwipeDownOnLeftEdge,
             .oneFingerSwipeUpOnRightEdge, .oneFingerSwipeDownOnRightEdge,
             .oneFingerSwipeLeftOnTopEdge, .oneFingerSwipeRightOnTopEdge,
             .oneFingerSwipeLeftOnBottomEdge, .oneFingerSwipeRightOnBottomEdge,
             .twoFingerSwipeUpOnLeftEdge, .twoFingerSwipeDownOnLeftEdge,
             .twoFingerSwipeUpOnRightEdge, .twoFingerSwipeDownOnRightEdge,
             .twoFingerSwipeLeftOnTopEdge, .twoFingerSwipeRightOnTopEdge,
             .twoFingerSwipeLeftOnBottomEdge, .twoFingerSwipeRightOnBottomEdge:
            true
        default:
            false
        }
    }
}

private extension TouchFrame {
    var isFullyInContact: Bool { touches.allSatisfy(\.isContact) }

    var center: (x: Double, y: Double) {
        let count = Double(touches.count)
        let x = touches.reduce(0) { $0 + $1.x } / count
        let y = touches.reduce(0) { $0 + $1.y } / count
        return (x, y)
    }

    var spread: Double {
        let center = center
        return touches.reduce(0) { $0 + hypot($1.x - center.x, $1.y - center.y) } / Double(touches.count)
    }

    var angle: Double {
        let ordered = touches.sorted { $0.id < $1.id }
        guard ordered.count >= 2 else { return 0 }
        return atan2(ordered[1].y - ordered[0].y, ordered[1].x - ordered[0].x)
    }

    var maxPressure: Double {
        touches.map(\.pressure).max() ?? 0
    }
}

private extension TouchPoint {
    func distance(to other: TouchPoint) -> Double {
        hypot(x - other.x, y - other.y)
    }

    func minimumDistance(to points: [TouchPoint]) -> Double {
        points.map { distance(to: $0) }.min() ?? 0
    }
}

private func distance(_ lhs: (x: Double, y: Double), _ rhs: (x: Double, y: Double)) -> Double {
    hypot(lhs.x - rhs.x, lhs.y - rhs.y)
}

private func normalizedAngle(_ angle: Double) -> Double {
    var result = angle
    while result > .pi { result -= .pi * 2 }
    while result < -.pi { result += .pi * 2 }
    return result
}
