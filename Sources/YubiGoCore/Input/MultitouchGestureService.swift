import Cocoa
import Darwin
import os

private struct MTPoint { var x: Float; var y: Float }
private struct MTVector { var position: MTPoint; var velocity: MTPoint }
private struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var pathIndex: Int32
    var state: UInt32
    var fingerID: Int32
    var handID: Int32
    var normalizedVector: MTVector
    var zTotal: Float
    var field9: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var absoluteVector: MTVector
    var field14: Int32
    var field15: Int32
    var zDensity: Float
}

extension TouchPoint {
    mutating func applyTrackpadContact(state: UInt32, majorAxis: Float, minorAxis: Float) {
        // MultitouchSupport の makeTouch / touching。離指途中のサンプルは接触の裏付けにしない。
        isContact = state == 3 || state == 4
        // ongchi/stylus の長軸 > 12 は機種依存。両軸がこれを超える広い接触だけを除外。
        isPalm = majorAxis > 12 && minorAxis > 12
    }
}

extension TouchFrame {
    var forGestureRecognition: TouchFrame {
        guard device == .trackpad else { return self }
        var frame = self
        // 生座標は上向き、認識器は下向き。ポインタとスクロールには生座標を渡す。
        for index in frame.touches.indices { frame.touches[index].y = 1 - touches[index].y }
        return frame
    }
}

private typealias MTCallback = @convention(c) (
    UnsafeMutableRawPointer?,
    UnsafeMutableRawPointer?,
    Int32,
    Double,
    Int32,
    UnsafeMutableRawPointer?
) -> Void

nonisolated(unsafe) var currentGestureProfile = GestureProfile()
nonisolated(unsafe) var currentProfileHasNotchPointerRules = false
nonisolated(unsafe) var currentProfileHasScreenPointerRules = false
nonisolated(unsafe) var currentProfileHasPointerMoveRules =
    currentProfileHasNotchPointerRules || currentProfileHasScreenPointerRules
nonisolated(unsafe) var currentProfileHasTouchScrollRules = false
private nonisolated(unsafe) var multitouchDeviceKinds = [UInt: TouchDeviceKind]()
/// トラックパッドの感知面のサイズ（mm）。指の正規化座標を mm に換算するのに使う
private nonisolated(unsafe) var multitouchSurfaceSizes = [UInt: CGSize]()
private nonisolated(unsafe) var loggedTouchFrames = 0
private nonisolated(unsafe) var lastTouchCount = -1
private let verboseInputLogging = UserDefaults.standard.bool(forKey: "verboseInputLogging")
private let tipTapTraceLogging = UserDefaults.standard.bool(forKey: "tipTapTraceLogging")
private let maxTipTapTraceFrames = 600

struct TouchScrollEvidence: Equatable, Sendable {
    let device: TouchDeviceKind
    let deltaY: Double
    let time: TimeInterval
    let bundleID: String?
    let sessionID: Int
    let deviceID: UInt?

    init(
        device: TouchDeviceKind,
        deltaY: Double,
        time: TimeInterval,
        bundleID: String?,
        sessionID: Int,
        deviceID: UInt? = nil
    ) {
        self.device = device
        self.deltaY = deltaY
        self.time = time
        self.bundleID = bundleID
        self.sessionID = sessionID
        self.deviceID = deviceID
    }
}

private let touchScrollEvidenceLock = NSLock()
private nonisolated(unsafe) var latestTouchScrollEvidence: TouchScrollEvidence?

struct MultitouchDeviceClassifier {
    static func kind(familyID: Int?, isBuiltIn: Bool) -> TouchDeviceKind {
        if familyID == 112 { return .magicMouse }
        if isBuiltIn { return .trackpad }
        if let familyID, familyID >= 98 { return .trackpad }
        return .trackpad
    }
}

@MainActor public final class MultitouchGestureService {
    public static let shared = MultitouchGestureService()

    private var handle: UnsafeMutableRawPointer?
    private var deviceList: CFArray?
    private var devices: [UnsafeMutableRawPointer] = []
    private var recognizer = GestureRecognizer()
    var typing = TypingActivity()
    var trackpadButtonPressed = false
    private var pendingTipTap: TouchFrame?
    private var tipTapReleaseTime: TimeInterval?
    private var consumingTipTapClick = false
    private static let clickWindow: TimeInterval = 0.048
    private var heldPID: pid_t?
    private var heldDown: CGEvent?
    private var heldUp: CGEvent?
    private var heldCandidate: (gesture: GestureKind, time: TimeInterval)?
    private var clickTimeout: Task<Void, Never>?
    private var lastRuleExecutionTimes = [UUID: TimeInterval]()
    private var recentTouchFrames: [TouchFrame] = []
    private var sessionBundleID: String?
    private var hasSession = false
    private var sessionDevice: TouchDeviceKind?
    private var discardingSession = false
    private var sessionDeviceID: UInt?
    private var recognitionBundleID: String?
    private var recognitionDevice: TouchDeviceKind?
    private var hasRecognitionBundle = false
    private var previousScrollFrame: TouchFrame?
    private var previousScrollBundleID: String?
    private var previousScrollDeviceID: UInt?
    private var scrollSessionID = 0
    private var scrollMovementActive = false
    private var scrollSessionInvalidated = false

    private typealias CreateDefault = @convention(c) () -> UnsafeMutableRawPointer?
    private typealias CreateList = @convention(c) () -> Unmanaged<CFArray>?
    private typealias Register = @convention(c) (UnsafeMutableRawPointer?, MTCallback, UnsafeMutableRawPointer?) -> Void
    private typealias Start = @convention(c) (UnsafeMutableRawPointer?, Int32) -> Int32
    private typealias GetFamilyID = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<Int32>?) -> Void
    private typealias IsBuiltIn = @convention(c) (UnsafeMutableRawPointer?) -> Bool
    private typealias GetSurfaceDimensions = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<Int32>?, UnsafeMutablePointer<Int32>?) -> Int32

    private var register: Register?
    private var startDevice: Start?

    private init() {}

    @MainActor public func start(profile: GestureProfile) {
        Self.updateProfile(profile)
        guard devices.isEmpty else { return }

        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        guard let handle = dlopen(path, RTLD_NOW) else {
            EventTapService.log("MultitouchSupport unavailable")
            return
        }
        self.handle = handle

        guard
            let create: CreateDefault = symbol("MTDeviceCreateDefault"),
            let register: Register = symbol("MTRegisterContactFrameCallbackWithRefcon"),
            let start: Start = symbol("MTDeviceStart")
        else {
            EventTapService.log("MultitouchSupport symbols unavailable")
            return
        }

        let familyID: GetFamilyID? = symbol("MTDeviceGetFamilyID")
        let isBuiltIn: IsBuiltIn? = symbol("MTDeviceIsBuiltIn")
        let surfaceDimensions: GetSurfaceDimensions? = symbol("MTDeviceGetSensorSurfaceDimensions")
        let devices = Self.selectedDevices(listed: listedDevices(), fallback: create())
        guard !devices.isEmpty else {
            EventTapService.log("MultitouchSupport devices unavailable")
            return
        }

        self.devices = unique(devices)
        self.register = register
        self.startDevice = start
        for device in self.devices {
            let family = Self.familyID(for: device, getter: familyID)
            let builtIn = isBuiltIn?(device) ?? false
            let kind = MultitouchDeviceClassifier.kind(familyID: family, isBuiltIn: builtIn)
            multitouchDeviceKinds[UInt(bitPattern: device)] = kind
            if let size = Self.surfaceSize(for: device, getter: surfaceDimensions) {
                multitouchSurfaceSizes[UInt(bitPattern: device)] = size
            }
            register(device, multitouchCallback, Unmanaged.passUnretained(self).toOpaque())
            let result = start(device, 0)
            EventTapService.log("Multitouch gesture service started device=0x\(String(UInt(bitPattern: device), radix: 16)) kind=\(kind.rawValue) familyID=\(family.map(String.init) ?? "nil") builtIn=\(builtIn) result=\(result)")
        }
    }

    nonisolated static func selectedDevices(listed: [UnsafeMutableRawPointer],
                                            fallback: UnsafeMutableRawPointer?) -> [UnsafeMutableRawPointer] {
        if !listed.isEmpty { return listed }
        return fallback.map { [$0] } ?? []
    }

    @MainActor public static func updateProfile(_ profile: GestureProfile) {
        currentGestureProfile = profile
        currentProfileHasNotchPointerRules = profile.hasNotchPointerRules
        currentProfileHasScreenPointerRules = profile.hasScreenPointerRules
        currentProfileHasPointerMoveRules = currentProfileHasNotchPointerRules || currentProfileHasScreenPointerRules
        currentProfileHasTouchScrollRules = Self.hasTouchScrollRules(profile)
        shared.refreshRecognizer(profile: profile)
    }

    fileprivate func handle(frame: TouchFrame, deviceID: UInt? = nil) {
        if currentProfileHasTouchScrollRules {
            updateScrollEvidence(frame: frame, frontmostBundleID: frontmostBundleID, deviceID: deviceID)
        }
        remember(frame)
        FingerGlow.shared.follow(frame)
        let frontmost = frontmostBundleID
        guard let match = matchedRule(for: frame.forGestureRecognition, frontmostBundleID: frontmost, deviceID: deviceID) else { return }
        let gesture = match.gesture
        let rule = match.rule
        let previousRuleTime = lastRuleExecutionTimes[rule.id]
        let debugLogging = verboseInputLogging || tipTapTraceLogging
        let frameTime = debugLogging ? String(format: "%.6f", frame.time) : ""
        let sinceRule =
            debugLogging
            ? previousRuleTime.map { String(format: "%.3f", frame.time - $0) } ?? "nil"
            : ""
        let tipTapTouchDuration =
            debugLogging && Self.isTipTap(gesture)
            ? recognizer.lastTipTapTouchDuration.map { String(format: "%.3f", $0) } ?? "nil"
            : "nil"

        lastRuleExecutionTimes[rule.id] = frame.time
        if verboseInputLogging {
            EventTapService.log(
                "Gesture recognized source=multitouch gesture=\(gesture.rawValue) frameTime=\(frameTime) sinceSameRule=\(sinceRule) tipTapTouchDuration=\(tipTapTouchDuration) frontmost=\(frontmost ?? "nil") matchedApp=\(rule.appBundleID) matchedName=\(rule.appName) ruleID=\(rule.id) action=\(rule.action.displayName)"
            )
        }
        if tipTapTraceLogging && (Self.isTipTap(gesture) || Self.isPressureDiagnosticGesture(gesture)) {
            EventTapService.log("Gesture trace source=multitouch gesture=\(gesture.rawValue) frames=[\(recentTouchTrace())]")
        }
        GestureActionExecutor.execute(rule.action)
        FingerGlow.shared.show(gesture, device: frame.device)
    }

    @MainActor
    func matchedRule(
        for frame: TouchFrame,
        frontmostBundleID: String?,
        deviceID: UInt? = nil
    ) -> (gesture: GestureKind, rule: GestureRule)? {
        if frame.touches.isEmpty, hasSession {
            if sessionDevice != frame.device { return nil }
            if let sessionDeviceID, let deviceID, sessionDeviceID != deviceID { return nil }
        }
        if frame.device == .trackpad, let pendingTipTap {
            let newContact = frame.touches.contains { point in
                !pendingTipTap.touches.contains { old in
                    // 接触開始時の仮ID 0 が同じ位置で実IDに変わる場合は同じ指。
                    old.id == point.id || (old.id == 0 && hypot(old.x - point.x, old.y - point.y) < 0.04)
                }
            }
            if newContact || frame.touches.count > pendingTipTap.touches.count
                || frame.time - pendingTipTap.time > GestureRecognizer.maximumTapDuration {
                self.pendingTipTap = nil
            } else {
                if tipTapReleaseTime == nil, frame.touches.count < pendingTipTap.touches.count {
                    tipTapReleaseTime = frame.time
                }
                self.pendingTipTap?.touches = frame.touches
            }
        }
        updateRecognitionConfiguration(for: frontmostBundleID, device: frame.device)
        if frame.touches.isEmpty {
            if hasSession && sessionBundleID != frontmostBundleID {
                refreshSession()
                return nil
            }
            if discardingSession {
                refreshSession()
                return nil
            }
            let match = matchCurrentFrame(frame, frontmostBundleID: frontmostBundleID)
            clearSession()
            return match
        } else if hasSession {
            if sessionBundleID != frontmostBundleID || sessionDevice != frame.device
                || (sessionDeviceID != nil && sessionDeviceID != deviceID)
            {
                recognizer.reset()
                discardingSession = true
            }
        } else {
            lastRuleExecutionTimes.removeAll(keepingCapacity: true)
            self.sessionBundleID = frontmostBundleID
            hasSession = true
            sessionDevice = frame.device
            sessionDeviceID = deviceID
        }

        return discardingSession ? nil : matchCurrentFrame(frame, frontmostBundleID: frontmostBundleID)
    }

    func resetClickTracking() {
        clearHeldClick()
        pendingTipTap = nil
        tipTapReleaseTime = nil
        trackpadButtonPressed = false
    }

    private func clearHeldClick() {
        clickTimeout?.cancel()
        clickTimeout = nil
        heldCandidate = nil
        heldPID = nil
        consumingTipTapClick = false
        heldDown = nil
        heldUp = nil
    }

    // 確定前に届いたクリックは短時間だけ保留。ドラッグ時は元の押下を移動より先に戻す。
    func filterClick(_ event: CGEvent, replay: (CGEvent) -> Void) -> Bool {
        let type = event.type
        let subtype = event.getIntegerValueField(.mouseEventSubtype)
        let hardware = event.getIntegerValueField(.eventSourceUnixProcessID) == 0
        guard EventTapService.isTrackpadPointerEvent(subtype: subtype) || (hardware && subtype == 0)
        else { return false }

        if let down = heldDown {
            if type == .leftMouseDragged, heldUp == nil {
                if hypot(event.location.x - down.location.x, event.location.y - down.location.y) < 3 { return true }
                releaseClick(replay)
                return false
            }
            if type == .leftMouseUp {
                heldUp = event.copy()
                return true
            }
            if type == .leftMouseDown { releaseClick(replay) }
        }

        if consumeTipTapClick(type: type, subtype: subtype, time: event.seconds, hardware: hardware) {
            return true
        }
        if type == .leftMouseDown, !discardingSession, !trackpadButtonPressed,
           let candidate = recognizer.tipTapCandidate,
           (-Self.clickWindow...GestureRecognizer.maximumTapDuration).contains(event.seconds - candidate.time),
           let rule = currentGestureProfile.matchingRule(for: candidate.gesture,
               frontmostBundleID: sessionBundleID, activeModifiers: ModifierKey.active, device: .trackpad),
           case .keyboardShortcut = rule.action, let down = event.copy() {
            heldPID = NSWorkspace.shared.frontmostApplication?.processIdentifier
            heldDown = down
            heldCandidate = candidate
            clickTimeout = Task { @MainActor [weak self] in
                try? await Task.sleep(for: .seconds(Self.clickWindow))
                guard !Task.isCancelled else { return }
                self?.releaseClick {
                    GestureActionExecutor.markSyntheticMouseEvent($0)
                    $0.post(tap: .cghidEventTap)
                }
            }
            return true
        }
        observeTrackpadClick(type: type, subtype: subtype, hardware: hardware)
        return false
    }

    func releaseClick(_ replay: (CGEvent) -> Void) {
        guard let down = heldDown else { return }
        defer { clearHeldClick() }
        if hasSession, let heldCandidate, heldCandidate.time == recognizer.tipTapCandidate?.time {
            discardingSession = true
        }
        guard heldPID == NSWorkspace.shared.frontmostApplication?.processIdentifier else { return }
        replay(down)
        if let heldUp { replay(heldUp) }
        trackpadButtonPressed = heldUp == nil
    }

    // TipTap は追加の指が触れた瞬間にも確定する。離指時に届く同じ操作のクリックだけを消費する。
    func consumeTipTapClick(type: CGEventType, subtype: Int64, time: TimeInterval, hardware: Bool) -> Bool {
        let trackpad = EventTapService.isTrackpadPointerEvent(subtype: subtype)
        guard trackpad || (hardware && subtype == 0) else { return false }
        switch type {
        case .leftMouseDown:
            consumingTipTapClick = false
            guard let pendingTipTap, (-Self.clickWindow...GestureRecognizer.maximumTapDuration).contains(time - pendingTipTap.time)
            else { return false }
            // subtype 0 はマウスと区別できない。追加の指の接触中か離指直後だけに限定。
            let nearRelease = tipTapReleaseTime.map { abs(time - $0) <= Self.clickWindow } ?? false
            guard trackpad || tipTapReleaseTime == nil || nearRelease else { return false }
            self.pendingTipTap = nil
            consumingTipTapClick = true
            return true
        case .leftMouseDragged:
            return consumingTipTapClick
        case .leftMouseUp:
            defer { consumingTipTapClick = false }
            return consumingTipTapClick
        default:
            return false
        }
    }

    func observeTrackpadClick(type: CGEventType, subtype: Int64, hardware: Bool) {
        let trackpad = EventTapService.isTrackpadPointerEvent(subtype: subtype)
        guard trackpad || (hardware && subtype == 0) else { return }
        switch type {
        case .leftMouseDown: trackpadButtonPressed = true
        case .leftMouseUp: trackpadButtonPressed = false
        default: break
        }
    }

    private func refreshRecognizer(profile: GestureProfile) {
        pendingTipTap = nil
        recognizer = GestureRecognizer(configuration: profile.recognitionConfiguration)
        lastRuleExecutionTimes.removeAll()
        recognitionBundleID = nil
        recognitionDevice = nil
        hasRecognitionBundle = false
        refreshSession()
    }

    private func refreshSession() {
        recognizer.reset()
        clearSession()
        previousScrollFrame = nil
        previousScrollBundleID = nil
        previousScrollDeviceID = nil
        scrollMovementActive = false
        scrollSessionInvalidated = false
        Self.setTouchScrollEvidence(nil)
    }

    private func clearSession() {
        sessionBundleID = nil
        hasSession = false
        sessionDevice = nil
        sessionDeviceID = nil
        discardingSession = false
    }

    private func updateScrollEvidence(frame: TouchFrame, frontmostBundleID: String?, deviceID: UInt?) {
        guard deviceID != nil else {
            scrollMovementActive = false
            scrollSessionInvalidated = false
            previousScrollFrame = nil
            previousScrollBundleID = nil
            previousScrollDeviceID = nil
            Self.setTouchScrollEvidence(nil)
            return
        }
        let differentDevice =
            previousScrollFrame.map { previous in
                previous.device != frame.device
                    || (previousScrollDeviceID != nil && deviceID != nil && previousScrollDeviceID != deviceID)
            } ?? false
        if frame.touches.isEmpty && differentDevice {
            Self.setTouchScrollEvidence(nil)
            return
        }
        guard Self.isScrollTouchCount(frame) else {
            scrollMovementActive = false
            scrollSessionInvalidated = false
            previousScrollFrame = nil
            previousScrollBundleID = nil
            previousScrollDeviceID = nil
            Self.setTouchScrollEvidence(nil)
            return
        }

        guard scrollMovementActive, previousScrollFrame != nil else {
            scrollSessionID += 1
            scrollMovementActive = true
            scrollSessionInvalidated = false
            previousScrollFrame = frame
            previousScrollBundleID = frontmostBundleID
            previousScrollDeviceID = deviceID
            Self.setTouchScrollEvidence(nil)
            return
        }

        let contextChanged = previousScrollBundleID != frontmostBundleID || previousScrollDeviceID != deviceID
        if contextChanged || scrollSessionInvalidated {
            scrollSessionInvalidated = true
            previousScrollFrame = frame
            previousScrollBundleID = frontmostBundleID
            previousScrollDeviceID = deviceID
            Self.setTouchScrollEvidence(nil)
            return
        }

        let evidence = Self.scrollEvidence(
            from: previousScrollFrame,
            to: frame,
            frontmostBundleID: frontmostBundleID,
            previousFrontmostBundleID: previousScrollBundleID,
            previousDeviceID: previousScrollDeviceID,
            deviceID: deviceID,
            sessionID: scrollSessionID)

        if let evidence {
            Self.setTouchScrollEvidence(
                TouchScrollEvidence(
                    device: evidence.device,
                    deltaY: evidence.deltaY,
                    time: evidence.time,
                    bundleID: evidence.bundleID,
                    sessionID: scrollSessionID,
                    deviceID: deviceID))
        } else {
            Self.setTouchScrollEvidence(nil)
        }
        previousScrollFrame = frame
        previousScrollBundleID = frontmostBundleID
        previousScrollDeviceID = deviceID
    }

    nonisolated static let scrollFrameGap: TimeInterval = 0.12

    nonisolated static func scrollEvidence(
        from previous: TouchFrame?,
        to current: TouchFrame,
        frontmostBundleID: String?,
        previousFrontmostBundleID: String? = nil,
        previousDeviceID: UInt? = nil,
        deviceID: UInt? = nil,
        sessionID: Int
    ) -> TouchScrollEvidence? {
        guard let previous,
            previous.device == current.device,
            isScrollTouchCount(previous),
            isScrollTouchCount(current),
            previousFrontmostBundleID == nil || previousFrontmostBundleID == frontmostBundleID,
            previousDeviceID == deviceID,
            Set(previous.touches.map(\.id)).count == previous.touches.count,
            Set(current.touches.map(\.id)).count == current.touches.count
        else { return nil }
        let elapsed = current.time - previous.time
        guard elapsed > 0, elapsed <= scrollFrameGap else { return nil }

        let deltas = current.touches.compactMap { point -> (dx: Double, dy: Double)? in
            guard let old = previous.touches.first(where: { $0.id == point.id }) else { return nil }
            return (point.x - old.x, point.y - old.y)
        }
        guard deltas.count == current.touches.count else { return nil }
        let deltaY = deltas.map(\.dy).reduce(0, +) / Double(deltas.count)
        guard abs(deltaY) >= 0.015,
            deltas.allSatisfy({ abs($0.dy) >= 0.005 && $0.dy.sign == deltaY.sign }),
            deltas.allSatisfy({ abs($0.dx) <= abs($0.dy) * 0.5 })
        else { return nil }
        return TouchScrollEvidence(
            device: current.device,
            deltaY: deltaY,
            time: current.time,
            bundleID: frontmostBundleID,
            sessionID: sessionID,
            deviceID: deviceID)
    }

    nonisolated static func currentTouchScrollEvidence(at time: TimeInterval) -> TouchScrollEvidence? {
        touchScrollEvidenceLock.lock()
        defer { touchScrollEvidenceLock.unlock() }
        guard let evidence = latestTouchScrollEvidence,
            time >= evidence.time,
            time - evidence.time <= scrollFrameGap
        else { return nil }
        return evidence
    }

    private static func setTouchScrollEvidence(_ evidence: TouchScrollEvidence?) {
        touchScrollEvidenceLock.lock()
        latestTouchScrollEvidence = evidence
        touchScrollEvidenceLock.unlock()
    }

    private nonisolated static func hasTouchScrollRules(_ profile: GestureProfile) -> Bool {
        profile.rules.contains {
            $0.isEnabled && !$0.requiredModifiers.isEmpty && $0.touchDevice != nil
                && ($0.gesture == .trackpadScrollUp || $0.gesture == .trackpadScrollDown || $0.gesture == .magicMouseScrollUp
                    || $0.gesture == .magicMouseScrollDown)
        }
    }

    private nonisolated static func isScrollTouchCount(_ frame: TouchFrame) -> Bool {
        switch frame.device {
        case .trackpad: frame.touches.count == 2
        case .magicMouse: frame.touches.count == 1
        case .touchBar: false
        }
    }

    private func updateRecognitionConfiguration(for frontmostBundleID: String?, device: TouchDeviceKind) {
        guard !hasRecognitionBundle || recognitionBundleID != frontmostBundleID || recognitionDevice != device else { return }
        recognitionBundleID = frontmostBundleID
        recognitionDevice = device
        hasRecognitionBundle = true
        let rules = currentGestureProfile.rules.filter {
            ($0.appBundleID == "BT.G" || $0.appBundleID == (frontmostBundleID ?? ""))
                && ($0.touchDevice == nil || $0.touchDevice == device)
        }
        recognizer = GestureRecognizer(configuration: GestureProfile(rules: rules).recognitionConfiguration)
    }

    private func matchCurrentFrame(
        _ frame: TouchFrame,
        frontmostBundleID: String?
    ) -> (gesture: GestureKind, rule: GestureRule)? {
        var frame = frame
        frame.typingActive = frame.device == .trackpad && typing.suppressesTap(at: ProcessInfo.processInfo.systemUptime)
        frame.trackpadButtonPressed = frame.device == .trackpad ? trackpadButtonPressed : nil
        let candidateTime = heldCandidate == nil ? nil : recognizer.tipTapCandidate?.time
        guard let gesture = recognizer.update(frame),
            let rule = currentGestureProfile.matchingRule(
                for: gesture,
                frontmostBundleID: frontmostBundleID,
                drawingName: recognizer.lastDrawingName,
                activeModifiers: ModifierKey.active,
                firstTouchFingerCount: recognizer.lastFirstTouchFingerCount,
                releasedFingerCount: recognizer.lastReleasedFingerCount,
                customTapSequence: recognizer.lastCustomTapSequence,
                device: frame.device)
        else { return nil }
        if frame.device == .trackpad, Self.isTipTap(gesture), case .keyboardShortcut = rule.action {
            if let heldCandidate, heldCandidate.gesture == gesture, heldCandidate.time == candidateTime {
                let awaitingUp = heldUp == nil
                clearHeldClick()
                consumingTipTapClick = awaitingUp
            } else {
                pendingTipTap = frame
                let anchors = switch gesture {
                case .tipTapLeft, .tipTapRight: 1
                case .tipTapLeftTwoFinger, .tipTapRightTwoFinger, .tipTapMiddle: 2
                case .tipTapLeftThreeFinger, .tipTapRightThreeFinger: 3
                default: 4
                }
                tipTapReleaseTime = frame.touches.count <= anchors ? frame.time : nil
            }
        }
        return (gesture, rule)
    }

    private var frontmostBundleID: String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    private func remember(_ frame: TouchFrame) {
        recentTouchFrames.append(frame)
        if recentTouchFrames.count > 12 {
            recentTouchFrames.removeFirst(recentTouchFrames.count - 12)
        }
    }

    private func recentTouchTrace() -> String {
        recentTouchFrames.map { frame in
            let time = String(format: "%.3f", frame.time)
            let touches = frame.touches.map { touch in
                let x = String(format: "%.3f", touch.x)
                let y = String(format: "%.3f", touch.y)
                let pressure = String(format: "%.2f", touch.pressure)
                return "\(touch.id)@\(x),\(y):p\(pressure)"
            }.joined(separator: " ")
            return "\(time):\(frame.touches.count){\(touches)}"
        }.joined(separator: " | ")
    }

    private static func maxPressure(in frame: TouchFrame) -> String {
        String(format: "%.2f", frame.touches.map(\.pressure).max() ?? 0)
    }

    nonisolated static func isTipTap(_ gesture: GestureKind) -> Bool {
        switch gesture {
        case .tipTapRight, .tipTapLeft, .tipTapRightTwoFinger, .tipTapLeftTwoFinger,
             .tipTapMiddle, .tipTapLeftThreeFinger, .tipTapRightThreeFinger,
             .tipTapLeftFourFinger, .tipTapRightFourFinger:
            true
        default:
            false
        }
    }

    nonisolated static func isPressureDiagnosticGesture(_ gesture: GestureKind) -> Bool {
        switch gesture {
        case .threeFingerClick, .threeFingerForceClick, .threeFingerClickHold,
             .threeFingerClickLeftFingerHarder, .threeFingerClickMiddleFingerHarder, .threeFingerClickRightFingerHarder,
             .threeFingerForceClickLeftFingerHarder, .threeFingerForceClickMiddleFingerHarder, .threeFingerForceClickRightFingerHarder,
             .threeFingerClickSwipeLeft, .threeFingerClickSwipeRight, .threeFingerClickSwipeUp, .threeFingerClickSwipeDown:
            true
        default:
            false
        }
    }

    private func symbol<T>(_ name: String) -> T? {
        guard let handle, let pointer = dlsym(handle, name) else { return nil }
        return unsafeBitCast(pointer, to: T.self)
    }

    private func listedDevices() -> [UnsafeMutableRawPointer] {
        guard let createList: CreateList = symbol("MTDeviceCreateList"),
              let list = createList() else { return [] }
        let cfArray = list.takeUnretainedValue()
        deviceList = cfArray
        return (cfArray as NSArray).compactMap { Unmanaged.passUnretained($0 as AnyObject).toOpaque() }
    }

    private static func familyID(for device: UnsafeMutableRawPointer,
                                 getter: GetFamilyID?) -> Int? {
        var family: Int32 = -1
        getter?(device, &family)
        return family >= 0 ? Int(family) : nil
    }

    /// 感知面のサイズは 1/100 mm 単位で返る
    private static func surfaceSize(for device: UnsafeMutableRawPointer,
                                    getter: GetSurfaceDimensions?) -> CGSize? {
        var width: Int32 = 0
        var height: Int32 = 0
        _ = getter?(device, &width, &height)
        guard width > 0, height > 0 else { return nil }
        return CGSize(width: Double(width) / 100, height: Double(height) / 100)
    }

    private func unique(_ devices: [UnsafeMutableRawPointer]) -> [UnsafeMutableRawPointer] {
        var seen = Set<UInt>()
        return devices.filter { seen.insert(UInt(bitPattern: $0)).inserted }
    }
}

private let multitouchCallback: MTCallback = { device, touches, count, timestamp, _, refcon in
    guard let refcon, count >= 0 else { return }
    let service = Unmanaged<MultitouchGestureService>.fromOpaque(refcon).takeUnretainedValue()
    let buffer: UnsafeBufferPointer<MTTouch>
    if count == 0 {
        buffer = UnsafeBufferPointer(start: nil, count: 0)
    } else {
        guard let touches else { return }
        let typedTouches = touches.bindMemory(to: MTTouch.self, capacity: Int(count))
        buffer = UnsafeBufferPointer(start: typedTouches, count: Int(count))
    }
    if shouldLogFrame(count: count) {
        let touches = buffer.map {
            let x = String(format: "%.3f", $0.normalizedVector.position.x)
            let y = String(format: "%.3f", $0.normalizedVector.position.y)
            let pressure = String(format: "%.2f", $0.zTotal)
            return "\($0.fingerID):s\($0.state)@\(x),\(y):p\(pressure)"
        }.joined(separator: " ")
        EventTapService.log("Multitouch frame raw count=\(count) touches=[\(touches)]")
        loggedTouchFrames += 1
        lastTouchCount = Int(count)
    }
    let deviceKind = device.flatMap { multitouchDeviceKinds[UInt(bitPattern: $0)] } ?? .trackpad
    let points = buffer.map {
        var point = TouchPoint(id: Int($0.fingerID),
                   x: Double($0.normalizedVector.position.x),
                   y: Double($0.normalizedVector.position.y),
                   pressure: Double($0.zTotal))
        if deviceKind == .trackpad {
            point.applyTrackpadContact(state: $0.state, majorAxis: $0.majorAxis, minorAxis: $0.minorAxis)
        }
        return point
    }
    if deviceKind == .trackpad, let size = device.flatMap({ multitouchSurfaceSizes[UInt(bitPattern: $0)] }) {
        // ポインタ移動は遅延を避けるため、メインスレッドへ回さずこのスレッドで処理する
        TrackpadPointerService.handle(touches: buffer.map {
            TrackpadTouch(id: Int($0.fingerID),
                          x: Double($0.normalizedVector.position.x) * size.width,
                          y: Double($0.normalizedVector.position.y) * size.height)
        })
    }
    let deviceID = device.map { UInt(bitPattern: $0) }
    let alignedTime = multitouchClocks.withLock { clocks in
        clocks[deviceID ?? 0, default: MultitouchClock()].align(
            hardwareTime: timestamp,
            uptime: ProcessInfo.processInfo.systemUptime)
    }
    let frame = TouchFrame(time: alignedTime, device: deviceKind, touches: points)
    Task { @MainActor in service.handle(frame: frame, deviceID: deviceID) }
}

/// MultitouchSupport のハードウェア時刻を systemUptime（CGEvent.seconds と同じ時計）へ揃える。
/// 連続フレーム間のハードウェア間隔を保ちつつ、スリープ復帰などで大きくずれたときだけ再同期する。
struct MultitouchClock: Sendable {
    private var offset: TimeInterval?
    private static let resyncThreshold: TimeInterval = 0.05

    mutating func align(hardwareTime: Double, uptime: TimeInterval) -> TimeInterval {
        if let offset, abs((hardwareTime + offset) - uptime) <= Self.resyncThreshold {
            return hardwareTime + offset
        }
        let nextOffset = uptime - hardwareTime
        offset = nextOffset
        return hardwareTime + nextOffset
    }
}

private let multitouchClocks = OSAllocatedUnfairLock(initialState: [UInt: MultitouchClock]())

private func shouldLogFrame(count: Int32) -> Bool {
    if verboseInputLogging {
        return count >= 2 || Int(count) != lastTouchCount || loggedTouchFrames < 120
    }
    guard tipTapTraceLogging, loggedTouchFrames < maxTipTapTraceFrames else { return false }
    return (1...3).contains(Int(count)) && (count >= 2 || Int(count) != lastTouchCount)
}
