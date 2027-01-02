import Cocoa

public nonisolated(unsafe) var currentCursorExtra: Double = 0.80
public nonisolated(unsafe) var currentScrollSpeedV: Double = 1.00
public nonisolated(unsafe) var currentScrollSpeedH: Double = 1.00
private nonisolated(unsafe) var eventTapPort: CFMachPort?
private nonisolated(unsafe) var eventTapRunLoopSource: CFRunLoopSource?
nonisolated(unsafe) var isSyntheticScroll = false
nonisolated(unsafe) var suppressedNormalMouseUpButtons = Set<Int>()
nonisolated(unsafe) var normalMouseDragStart = [Int: CGPoint]()
nonisolated(unsafe) var normalMouseDragFired = Set<Int>()
nonisolated(unsafe) var normalMouseDownTime = [Int: TimeInterval]()
nonisolated(unsafe) var normalMouseLongPressFired = Set<Int>()
nonisolated(unsafe) var normalMouseFirstScrollFired = false
nonisolated(unsafe) var normalMouseLastScrollTime: TimeInterval?
private nonisolated(unsafe) var touchScrollFiredSessionID: Int?
nonisolated(unsafe) var keyboardShortcutRecognizer = KeyboardShortcutRecognizer()
nonisolated(unsafe) var keySequenceRecognizer = KeySequenceRecognizer()
nonisolated(unsafe) var screenPointerRecognizer = ScreenPointerRecognizer()
nonisolated(unsafe) var notchPointerRecognizer = NotchPointerRecognizer()

public struct KeyboardTriggerPlan: Equatable, Sendable {
    public var action: GestureAction
    public var consumeOriginalEvent: Bool

    public init(action: GestureAction, consumeOriginalEvent: Bool) {
        self.action = action
        self.consumeOriginalEvent = consumeOriginalEvent
    }
}

public struct KeyRemapPlan: Equatable, Sendable {
    public var key: ShortcutKey
    public var phase: KeyPhase

    public init(key: ShortcutKey, phase: KeyPhase) {
        self.key = key
        self.phase = phase
    }
}

public struct MIDIActionPlan: Equatable, Sendable {
    public var action: GestureAction
    public var trigger: MIDITrigger

    public init(action: GestureAction, trigger: MIDITrigger) {
        self.action = action
        self.trigger = trigger
    }
}

struct TouchScrollInput: Equatable, Sendable {
    let evidence: TouchScrollEvidence
    let eventTime: TimeInterval
    let isContinuous: Bool
    let momentumPhase: Int64
    let scrollPhase: Int64
    let frontmostBundleID: String?
    let nativeDeltaX: Double?
    let nativeDeltaY: Double?

    init(
        evidence: TouchScrollEvidence,
        eventTime: TimeInterval,
        isContinuous: Bool,
        momentumPhase: Int64,
        scrollPhase: Int64,
        frontmostBundleID: String? = nil,
        nativeDeltaX: Double? = nil,
        nativeDeltaY: Double? = nil
    ) {
        self.evidence = evidence
        self.eventTime = eventTime
        self.isContinuous = isContinuous
        self.momentumPhase = momentumPhase
        self.scrollPhase = scrollPhase
        self.frontmostBundleID = frontmostBundleID
        self.nativeDeltaX = nativeDeltaX
        self.nativeDeltaY = nativeDeltaY
    }
}

// キーの内容は保持せず、押下中の数と最後の入力時刻だけを扱う。
struct TypingActivity {
    private var heldCount = 0
    private var lastEventTime: TimeInterval?

    mutating func observe(type: CGEventType, keyCode: CGKeyCode, sourcePID: Int64,
                          sourceState: Int64, isRepeat: Bool, time: TimeInterval) {
        guard type == .keyDown || type == .keyUp, sourcePID == 0,
              sourceState == CGEventSourceStateID.hidSystemState.rawValue,
              !(54...63).contains(keyCode) else { return } // 左右の修飾キー、Caps Lock、Fn
        if let lastEventTime, time - lastEventTime > Self.holdTimeout { heldCount = 0 }
        if !isRepeat { heldCount = max(0, heldCount + (type == .keyDown ? 1 : -1)) }
        lastEventTime = time
    }

    // キーアップ欠落時に抑止を固定しない。リピート中は入力ごとに延長する。
    private static let holdTimeout: TimeInterval = 1

    func suppressesTap(at time: TimeInterval) -> Bool {
        // 最大タップ時間の間に入力があれば、接触開始時点からそのタップを除外する。
        guard let lastEventTime else { return false }
        return time - lastEventTime <= (heldCount > 0 ? Self.holdTimeout : GestureRecognizer.maximumTapDuration)
    }
}

public struct EventTapService {
    private static let metalBundleIDs: Set<String> = ["com.ogura.metal", "com.ogura.metal.dev"]

    @MainActor public static func start(state: AppState) {
        syncFromState(state)
        log("start: cursorExtra=\(currentCursorExtra) scrollV=\(currentScrollSpeedV) scrollH=\(currentScrollSpeedH)")

        if eventTapPort != nil {
            log("Event tap already started")
            return
        }

        let eventMask: CGEventMask =
            (1 << CGEventType.mouseMoved.rawValue) |
            (1 << CGEventType.leftMouseDown.rawValue) |
            (1 << CGEventType.leftMouseUp.rawValue) |
            (1 << CGEventType.rightMouseDown.rawValue) |
            (1 << CGEventType.rightMouseUp.rawValue) |
            (1 << CGEventType.otherMouseDown.rawValue) |
            (1 << CGEventType.otherMouseUp.rawValue) |
            (1 << CGEventType.leftMouseDragged.rawValue) |
            (1 << CGEventType.rightMouseDragged.rawValue) |
            (1 << CGEventType.otherMouseDragged.rawValue) |
            (1 << CGEventType.scrollWheel.rawValue) |
            (1 << CGEventType.keyDown.rawValue) |
            (1 << CGEventType.keyUp.rawValue) |
            (1 << CGEventType.flagsChanged.rawValue)

        guard let tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: eventMask,
            callback: eventTapCallback,
            userInfo: nil
        ) else {
            log("ERROR: CGEvent.tapCreate failed (no accessibility permission?)")
            return
        }

        let runLoopSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        eventTapPort = tap
        eventTapRunLoopSource = runLoopSource
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        log("Event tap created and enabled")
    }

    public static func log(_ message: @autoclosure () -> String) {
        #if DEBUG
        guard diagnosticsEnabled else { return }
        FileHandle.standardError.write(Data("[YubiGo! \(Date())] \(message())\n".utf8))
        #endif
    }

    #if DEBUG
    private static let diagnosticsEnabled = UserDefaults.standard.bool(forKey: "verboseInputLogging")
        || UserDefaults.standard.bool(forKey: "tipTapTraceLogging")
    #endif

    @MainActor public static func syncFromState(_ state: AppState) {
        currentCursorExtra = state.cursorSpeed - 1.0
        currentScrollSpeedV = state.scrollSpeedV
        currentScrollSpeedH = state.scrollSpeedH
    }

    static func reenableEventTap(reason: String) {
        guard let tap = eventTapPort else {
            log("Event tap disabled (\(reason)) but tap port is missing")
            return
        }
        log("Event tap disabled (\(reason)); re-enabling")
        CGEvent.tapEnable(tap: tap, enable: true)
    }

    /// トラックパッド由来のポインタイベントか。macOS はトラックパッドの移動に subtype touch (3) を付ける
    public static func isTrackpadPointerEvent(subtype: Int64) -> Bool {
        subtype == Int64(NSEvent.EventSubtype.touch.rawValue)
    }

    public static func normalMouseScrollGesture(deltaX: Double, deltaY: Double) -> GestureKind? {
        guard max(abs(deltaX), abs(deltaY)) > 0 else { return nil }
        if abs(deltaX) > abs(deltaY) {
            return deltaX > 0 ? .normalMouseScrollRight : .normalMouseScrollLeft
        }
        return deltaY > 0 ? .normalMouseScrollUp : .normalMouseScrollDown
    }

    public static func normalMouseFirstScrollGesture(deltaX: Double, deltaY: Double, alreadyFired: Bool) -> GestureKind? {
        guard !alreadyFired else { return nil }
        return switch normalMouseScrollGesture(deltaX: deltaX, deltaY: deltaY) {
        case .normalMouseScrollDown: .normalMouseFirstScrollDown
        case .normalMouseScrollUp: .normalMouseFirstScrollUp
        case .normalMouseScrollLeft: .normalMouseFirstScrollLeft
        case .normalMouseScrollRight: .normalMouseFirstScrollRight
        default: nil
        }
    }

    public static func normalMouseScrollSequenceHasFired(alreadyFired: Bool,
                                                         lastScrollTime: TimeInterval?,
                                                         currentTime: TimeInterval,
                                                         idleTimeout: TimeInterval = 0.35) -> Bool {
        guard let lastScrollTime, currentTime - lastScrollTime <= idleTimeout else { return false }
        return alreadyFired
    }

    public static func modifiedScrollDelta(deltaX: Double,
                                           deltaY: Double,
                                           isContinuous: Bool,
                                           time: TimeInterval,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?,
                                           activeModifiers: Set<ModifierKey>) -> ScrollEventDelta? {
        var pipeline = profile.scrollModifierPipeline(frontmostBundleID: frontmostBundleID,
                                                      activeModifiers: activeModifiers)
        let input = ScrollEventDelta(x: deltaX, y: deltaY, isContinuous: isContinuous, time: time)
        guard let output = pipeline.apply(input),
              discreteScrollDelta(output.x) != nil, discreteScrollDelta(output.y) != nil else { return nil }
        return output
    }

    // Multiple modifiers can overflow even if every individual factor was representable.
    static func discreteScrollDelta(_ value: Double) -> Int64? {
        Int64(exactly: value.rounded())
    }

    static func activeModifiers(for flags: CGEventFlags) -> Set<ModifierKey> {
        var result = Set<ModifierKey>()
        if flags.contains(.maskCommand) { result.insert(.command) }
        if flags.contains(.maskAlternate) { result.insert(.option) }
        if flags.contains(.maskControl) { result.insert(.control) }
        if flags.contains(.maskShift) { result.insert(.shift) }
        if flags.contains(.maskSecondaryFn) { result.insert(.function) }
        return result
    }

    static func shouldDispatchTouchScroll(_ input: TouchScrollInput, firedSessionID: Int?) -> Bool {
        guard input.isContinuous,
            input.eventTime >= input.evidence.time,
            input.eventTime - input.evidence.time <= MultitouchGestureService.scrollFrameGap,
            input.momentumPhase == 0,
            input.scrollPhase & 12 == 0,
            firedSessionID != input.evidence.sessionID,
            input.frontmostBundleID == nil || input.frontmostBundleID == input.evidence.bundleID
        else { return false }
        if let x = input.nativeDeltaX, let y = input.nativeDeltaY,
            y == 0 || abs(y) <= abs(x)
        {
            return false
        }
        return true
    }

    static func touchScrollGesture(device: TouchDeviceKind, deltaY: Double) -> GestureKind? {
        guard deltaY != 0 else { return nil }
        return switch (device, deltaY > 0) {
        case (.trackpad, true): .trackpadScrollUp
        case (.trackpad, false): .trackpadScrollDown
        case (.magicMouse, true): .magicMouseScrollUp
        case (.magicMouse, false): .magicMouseScrollDown
        case (.touchBar, _): nil
        }
    }

    static func touchScrollRule(
        for gesture: GestureKind,
        profile: GestureProfile,
        frontmostBundleID: String?,
        device: TouchDeviceKind,
        activeModifiers: Set<ModifierKey>
    ) -> GestureRule? {
        guard let frontmostBundleID, !metalBundleIDs.contains(frontmostBundleID) else { return nil }
        func best(for bundleID: String) -> GestureRule? {
            var result: GestureRule?
            for rule in profile.rules {
                guard rule.isEnabled,
                    rule.appBundleID == bundleID,
                    rule.gesture == gesture,
                    rule.touchDevice == device,
                    !rule.requiredModifiers.isEmpty,
                    rule.requiredModifiers.isSubset(of: activeModifiers)
                else { continue }
                if result.map({ rule.requiredModifiers.count > $0.requiredModifiers.count }) ?? true {
                    result = rule
                }
            }
            return result
        }
        return best(for: frontmostBundleID) ?? best(for: "BT.G")
    }

    static func normalMouseScrollButtonNumber(pressedButtons: [Int: TimeInterval]) -> Int? {
        pressedButtons.keys.sorted().first
    }

    static func normalMouseButtonComboNumbers(pressedButtons: [Int: TimeInterval]) -> [Int]? {
        pressedButtons.count >= 2 ? pressedButtons.keys.sorted() : nil
    }

    public static func normalMouseButtonGesture(buttonNumber: Int, clickCount: Int) -> GestureKind? {
        guard (0...23).contains(buttonNumber) else { return nil }
        return switch clickCount {
        case 1: .normalMouseClick
        case 2: .normalMouseDoubleClick
        case 3: .normalMouseTripleClick
        case 4: .normalMouseQuadrupleClick
        default: nil
        }
    }

    public static func normalMouseDragGesture(dx: Double, dy: Double, continuous: Bool) -> GestureKind? {
        guard max(abs(dx), abs(dy)) >= 12 else { return nil }
        if abs(dx) > abs(dy) {
            if continuous { return dx > 0 ? .normalMouseDragRightContinuous : .normalMouseDragLeftContinuous }
            return dx > 0 ? .normalMouseDragRight : .normalMouseDragLeft
        }
        if continuous { return dy > 0 ? .normalMouseDragDownContinuous : .normalMouseDragUpContinuous }
        return dy > 0 ? .normalMouseDragDown : .normalMouseDragUp
    }

    public static func normalMouseReleaseGestures(holdDuration: TimeInterval) -> [GestureKind] {
        holdDuration >= 0.50
            ? [.normalMouseButtonRelease, .normalMouseButtonReleaseAfterLongPress]
            : [.normalMouseButtonRelease, .normalMouseButtonQuickRelease]
    }

    public static func normalMouseLongPressGesture(holdDuration: TimeInterval, alreadyFired: Bool) -> GestureKind? {
        holdDuration >= 0.50 && !alreadyFired ? .normalMouseLongPress : nil
    }

    public static func keyboardInputEvent(type: CGEventType,
                                          keyCode: CGKeyCode,
                                          flags: CGEventFlags,
                                          time: TimeInterval) -> KeyboardInputEvent? {
        guard let key = ShortcutKey(keyCode: keyCode) else { return nil }
        switch type {
        case .keyDown:
            return KeyboardInputEvent(key: key, phase: .down, time: time)
        case .keyUp:
            return KeyboardInputEvent(key: key, phase: .up, time: time)
        case .flagsChanged:
            guard let flag = key.modifierEventFlag else { return nil }
            return KeyboardInputEvent(key: key,
                                      phase: flags.contains(flag) ? .down : .up,
                                      time: time)
        default:
            return nil
        }
    }

    public static func keyboardTriggerPlan(event: KeyboardInputEvent,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?,
                                           keyboardShortcutRecognizer: inout KeyboardShortcutRecognizer,
                                           keySequenceRecognizer: inout KeySequenceRecognizer) -> KeyboardTriggerPlan? {
        if let rule = profile.firstKeyboardRule(gesture: .keyboardShortcutTrigger, frontmostBundleID: frontmostBundleID, matching: { rule in
            guard let trigger = rule.configuration?.keyboardShortcutTrigger,
                  keyboardShortcutRecognizer.update(event, trigger: trigger) else { return false }
            return true
        }) {
            return KeyboardTriggerPlan(action: rule.action, consumeOriginalEvent: true)
        }

        guard event.phase == .down else { return nil }
        keySequenceRecognizer.update(event)
        if let rule = profile.firstKeyboardRule(gesture: .keySequence, frontmostBundleID: frontmostBundleID, matching: { rule in
            guard let trigger = rule.configuration?.keySequenceTrigger,
                  keySequenceRecognizer.matches(trigger) else { return false }
            return true
        }) {
            return KeyboardTriggerPlan(action: rule.action, consumeOriginalEvent: false)
        }
        return nil
    }

    public static func keyRemapPlan(event: KeyboardInputEvent,
                                    profile: GestureProfile,
                                    frontmostBundleID: String?,
                                    keyboardIdentifier: String? = nil) -> KeyRemapPlan? {
        guard let rule = profile.firstKeyboardRule(gesture: .keyRemap, frontmostBundleID: frontmostBundleID, matching: { rule in
            guard let trigger = rule.configuration?.keyRemapTrigger,
                  trigger.from == event.key,
                  trigger.keyboardIdentifier == nil || trigger.keyboardIdentifier == keyboardIdentifier
            else { return false }
            return true
        }),
        let trigger = rule.configuration?.keyRemapTrigger else {
            return nil
        }
        return KeyRemapPlan(key: trigger.to, phase: event.phase)
    }

    public static func screenPointerAction(location: CGPoint,
                                           screenFrame: CGRect,
                                           time: TimeInterval,
                                           isDragging: Bool,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?,
                                           recognizer: inout ScreenPointerRecognizer) -> GestureAction? {
        let pairs = screenPointerRules(in: profile, frontmostBundleID: frontmostBundleID).compactMap { rule in
            rule.configuration?.screenPointerTrigger.map { ($0, rule.action) }
        }
        let triggers = pairs.map(\.0)
        guard !triggers.isEmpty else { return nil }
        let hits = recognizer.recognizedTriggers(location: location,
                                                 screenFrame: screenFrame,
                                                 time: time,
                                                 isDragging: isDragging,
                                                 triggers: triggers)
        return hits.first.flatMap { hit in pairs.first { $0.0 == hit }?.1 }
    }

    public static func windowPointerAction(target: WindowPointerTarget,
                                           buttonNumber: Int,
                                           clickCount: Int,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?) -> GestureAction? {
        let recognizer = WindowPointerRecognizer()
        for rule in windowPointerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.windowPointerTrigger,
                  recognizer.recognize(target: target,
                                       buttonNumber: buttonNumber,
                                       clickCount: clickCount,
                                       trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func notchPointerAction(location: CGPoint,
                                          notchRect: CGRect,
                                          menuBarRect: CGRect,
                                          buttonNumber: Int,
                                          clickCount: Int,
                                          profile: GestureProfile,
                                          frontmostBundleID: String?,
                                          recognizer: NotchPointerRecognizer?) -> GestureAction? {
        let detector = recognizer ?? NotchPointerRecognizer()
        for rule in notchPointerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.notchPointerTrigger,
                  detector.recognize(location: location,
                                     notchRect: notchRect,
                                     menuBarRect: menuBarRect,
                                     buttonNumber: buttonNumber,
                                     clickCount: clickCount,
                                     trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func notchPointerMoveAction(location: CGPoint,
                                              notchRect: CGRect,
                                              menuBarRect: CGRect,
                                              profile: GestureProfile,
                                              frontmostBundleID: String?,
                                              recognizer: inout NotchPointerRecognizer) -> GestureAction? {
        let pairs = notchPointerRules(in: profile, frontmostBundleID: frontmostBundleID).compactMap { rule in
            rule.configuration?.notchPointerTrigger.map { ($0, rule.action) }
        }
        let hits = recognizer.recognizedTriggers(location: location,
                                                 notchRect: notchRect,
                                                 menuBarRect: menuBarRect,
                                                 triggers: pairs.map(\.0))
        return hits.first.flatMap { hit in pairs.first { $0.0 == hit }?.1 }
    }

    public static func batteryAction(state: BatteryState,
                                     profile: GestureProfile,
                                     frontmostBundleID: String?,
                                     recognizer: inout BatteryRecognizer) -> GestureAction? {
        for rule in batteryRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.batteryTrigger,
                  recognizer.recognize(state, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func wifiAction(state: WiFiState,
                                  profile: GestureProfile,
                                  frontmostBundleID: String?,
                                  recognizer: inout WiFiRecognizer) -> GestureAction? {
        for rule in wifiRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.wifiTrigger,
                  recognizer.recognize(state, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func applicationEventAction(event: ApplicationEvent,
                                              profile: GestureProfile,
                                              frontmostBundleID: String?,
                                              recognizer: ApplicationEventRecognizer = ApplicationEventRecognizer()) -> GestureAction? {
        let bundleID = event.bundleIdentifier ?? frontmostBundleID
        for rule in applicationEventRules(in: profile, bundleID: bundleID) {
            guard let trigger = rule.configuration?.applicationEventTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func systemEventAction(event: SystemEvent,
                                         profile: GestureProfile,
                                         frontmostBundleID: String?,
                                         recognizer: SystemEventRecognizer = SystemEventRecognizer()) -> GestureAction? {
        for rule in systemEventRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.systemEventTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func displayAction(event: DisplayEvent,
                                     profile: GestureProfile,
                                     frontmostBundleID: String?,
                                     recognizer: DisplayRecognizer = DisplayRecognizer()) -> GestureAction? {
        for rule in displayRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.displayTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func usbDeviceAction(event: USBDeviceEvent,
                                       profile: GestureProfile,
                                       frontmostBundleID: String?,
                                       recognizer: USBDeviceRecognizer = USBDeviceRecognizer()) -> GestureAction? {
        for rule in usbDeviceRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.usbDeviceTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func bluetoothDeviceAction(event: BluetoothDeviceEvent,
                                             profile: GestureProfile,
                                             frontmostBundleID: String?,
                                             recognizer: BluetoothDeviceRecognizer = BluetoothDeviceRecognizer()) -> GestureAction? {
        for rule in bluetoothDeviceRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.bluetoothDeviceTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func bleProximityAction(event: BLEProximityEvent,
                                          profile: GestureProfile,
                                          frontmostBundleID: String?,
                                          recognizer: BLEProximityRecognizer = BLEProximityRecognizer()) -> GestureAction? {
        for rule in bleProximityRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.bleProximityTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func distributedNotificationAction(event: DistributedNotificationEvent,
                                                     profile: GestureProfile,
                                                     frontmostBundleID: String?,
                                                     recognizer: DistributedNotificationRecognizer = DistributedNotificationRecognizer()) -> GestureAction? {
        for rule in distributedNotificationRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.distributedNotificationTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func fileChangeAction(event: FileChangeEvent,
                                        profile: GestureProfile,
                                        frontmostBundleID: String?,
                                        recognizer: FileChangeRecognizer = FileChangeRecognizer()) -> GestureAction? {
        for rule in fileChangeRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.fileChangeTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func inputSourceAction(event: InputSourceEvent,
                                         profile: GestureProfile,
                                         frontmostBundleID: String?,
                                         recognizer: InputSourceRecognizer = InputSourceRecognizer()) -> GestureAction? {
        for rule in inputSourceRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.inputSourceTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func didOpenURLAction(event: DidOpenURLEvent,
                                        profile: GestureProfile,
                                        frontmostBundleID: String?,
                                        recognizer: DidOpenURLRecognizer = DidOpenURLRecognizer()) -> GestureAction? {
        for rule in didOpenURLRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.didOpenURLTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func dataTriggerAction(event: DataTriggerEvent,
                                         profile: GestureProfile,
                                         frontmostBundleID: String?,
                                         recognizer: DataTriggerRecognizer = DataTriggerRecognizer()) -> GestureAction? {
        for rule in dataTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.dataTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func variableTriggerAction(event: VariableTriggerEvent,
                                             profile: GestureProfile,
                                             frontmostBundleID: String?,
                                             recognizer: VariableTriggerRecognizer = VariableTriggerRecognizer()) -> GestureAction? {
        for rule in variableTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.variableTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func audioDeviceAction(event: AudioDeviceEvent,
                                         profile: GestureProfile,
                                         frontmostBundleID: String?,
                                         recognizer: AudioDeviceRecognizer = AudioDeviceRecognizer()) -> GestureAction? {
        for rule in audioDeviceRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.audioDeviceTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func powerModeAction(event: PowerModeEvent,
                                       profile: GestureProfile,
                                       frontmostBundleID: String?,
                                       recognizer: PowerModeRecognizer = PowerModeRecognizer()) -> GestureAction? {
        for rule in powerModeRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.powerModeTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func notificationTriggerAction(event: NotificationTriggerEvent,
                                                 profile: GestureProfile,
                                                 frontmostBundleID: String?,
                                                 recognizer: NotificationTriggerRecognizer = NotificationTriggerRecognizer()) -> GestureAction? {
        for rule in notificationTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.notificationTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func scriptConditionTriggerAction(event: ScriptConditionTriggerEvent,
                                                    profile: GestureProfile,
                                                    frontmostBundleID: String?,
                                                    recognizer: inout ScriptConditionTriggerRecognizer) -> GestureAction? {
        for rule in scriptConditionTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.scriptConditionTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func dateTimeTriggerAction(event: DateTimeTriggerEvent,
                                             profile: GestureProfile,
                                             frontmostBundleID: String?,
                                             calendar: Calendar = .current,
                                             recognizer: inout DateTimeTriggerRecognizer) -> GestureAction? {
        for rule in dateTimeTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.dateTimeTrigger,
                  recognizer.recognize(event, trigger: trigger, calendar: calendar) else { continue }
            return rule.action
        }
        return nil
    }

    public static func machineTriggerAction(event: MachineTriggerEvent,
                                            profile: GestureProfile,
                                            frontmostBundleID: String?,
                                            recognizer: MachineTriggerRecognizer = MachineTriggerRecognizer()) -> GestureAction? {
        for rule in machineTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.machineTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func conditionalActivationTriggerAction(event: ConditionalActivationTriggerEvent,
                                                          profile: GestureProfile,
                                                          frontmostBundleID: String?,
                                                          recognizer: ConditionalActivationTriggerRecognizer = ConditionalActivationTriggerRecognizer()) -> GestureAction? {
        for rule in conditionalActivationTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.conditionalActivationTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func bttMobileTriggerAction(event: BTTMobileTriggerEvent,
                                              profile: GestureProfile,
                                              frontmostBundleID: String?,
                                              recognizer: BTTMobileTriggerRecognizer = BTTMobileTriggerRecognizer()) -> GestureAction? {
        for rule in bttMobileTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.bttMobileTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func dockIconTriggerAction(event: DockIconTriggerEvent,
                                             profile: GestureProfile,
                                             frontmostBundleID: String?,
                                             recognizer: DockIconTriggerRecognizer = DockIconTriggerRecognizer()) -> GestureAction? {
        for rule in dockIconTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.dockIconTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func finderContextMenuTriggerAction(event: FinderContextMenuTriggerEvent,
                                                      profile: GestureProfile,
                                                      frontmostBundleID: String?,
                                                      recognizer: FinderContextMenuTriggerRecognizer = FinderContextMenuTriggerRecognizer()) -> GestureAction? {
        for rule in finderContextMenuTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.finderContextMenuTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func inputTextTriggerAction(event: InputTextTriggerEvent,
                                              profile: GestureProfile,
                                              frontmostBundleID: String?,
                                              recognizer: InputTextTriggerRecognizer = InputTextTriggerRecognizer()) -> GestureAction? {
        for rule in inputTextTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.inputTextTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func logitechCraftCrownAction(event: LogitechCraftCrownEvent,
                                                profile: GestureProfile,
                                                frontmostBundleID: String?,
                                                recognizer: LogitechCraftCrownRecognizer = LogitechCraftCrownRecognizer()) -> GestureAction? {
        for rule in logitechCraftCrownRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.logitechCraftCrownTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func triggerPluginAction(event: TriggerPluginEvent,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?,
                                           recognizer: TriggerPluginRecognizer = TriggerPluginRecognizer()) -> GestureAction? {
        for rule in triggerPluginRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.triggerPlugin,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func aiTriggerAction(event: AITriggerEvent,
                                       profile: GestureProfile,
                                       frontmostBundleID: String?,
                                       recognizer: AITriggerRecognizer = AITriggerRecognizer()) -> GestureAction? {
        for rule in aiTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.aiTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func namedTriggerAction(event: NamedTriggerEvent,
                                          profile: GestureProfile,
                                          frontmostBundleID: String?,
                                          recognizer: NamedTriggerRecognizer = NamedTriggerRecognizer()) -> GestureAction? {
        for rule in namedTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.namedTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func menuBarIconTriggerAction(event: MenuBarIconTriggerEvent,
                                                profile: GestureProfile,
                                                frontmostBundleID: String?,
                                                recognizer: MenuBarIconTriggerRecognizer = MenuBarIconTriggerRecognizer()) -> GestureAction? {
        for rule in menuBarIconTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.menuBarIconTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func surfaceItemTriggerAction(event: SurfaceItemTriggerEvent,
                                                profile: GestureProfile,
                                                frontmostBundleID: String?,
                                                recognizer: SurfaceItemTriggerRecognizer = SurfaceItemTriggerRecognizer()) -> GestureAction? {
        for rule in surfaceItemTriggerRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.surfaceItemTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func streamDeckAction(event: StreamDeckEvent,
                                        profile: GestureProfile,
                                        frontmostBundleID: String?,
                                        recognizer: StreamDeckRecognizer = StreamDeckRecognizer()) -> GestureAction? {
        for rule in streamDeckRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.streamDeckTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    public static func midiAction(event: MIDIEvent,
                                  profile: GestureProfile,
                                  frontmostBundleID: String?,
                                  recognizer: inout MIDIRecognizer) -> GestureAction? {
        midiActionPlan(event: event,
                       profile: profile,
                       frontmostBundleID: frontmostBundleID,
                       recognizer: &recognizer)?.action
    }

    public static func midiActionPlan(event: MIDIEvent,
                                      profile: GestureProfile,
                                      frontmostBundleID: String?,
                                      recognizer: inout MIDIRecognizer) -> MIDIActionPlan? {
        for rule in midiRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.midiTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return MIDIActionPlan(action: rule.action, trigger: trigger)
        }
        return nil
    }

    public static func genericDeviceAction(event: GenericDeviceEvent,
                                           profile: GestureProfile,
                                           frontmostBundleID: String?,
                                           recognizer: GenericDeviceRecognizer = GenericDeviceRecognizer()) -> GestureAction? {
        for rule in genericDeviceRules(in: profile, frontmostBundleID: frontmostBundleID) {
            guard let trigger = rule.configuration?.genericDeviceTrigger,
                  recognizer.recognize(event, trigger: trigger) else { continue }
            return rule.action
        }
        return nil
    }

    private static func screenPointerRules(in profile: GestureProfile,
                                           frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.screenPointerTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.screenPointerTrigger != nil }
    }

    private static func windowPointerRules(in profile: GestureProfile,
                                           frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.windowPointerTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.windowPointerTrigger != nil }
    }

    private static func notchPointerRules(in profile: GestureProfile,
                                          frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.notchPointerTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.notchPointerTrigger != nil }
    }

    private static func batteryRules(in profile: GestureProfile,
                                     frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.batteryTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.batteryTrigger != nil }
    }

    private static func wifiRules(in profile: GestureProfile,
                                  frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.wifiTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.wifiTrigger != nil }
    }

    private static func applicationEventRules(in profile: GestureProfile,
                                              bundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == bundleID && $0.configuration?.applicationEventTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.applicationEventTrigger != nil }
    }

    private static func systemEventRules(in profile: GestureProfile,
                                         frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.systemEventTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.systemEventTrigger != nil }
    }

    private static func displayRules(in profile: GestureProfile,
                                     frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.displayTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.displayTrigger != nil }
    }

    private static func usbDeviceRules(in profile: GestureProfile,
                                       frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.usbDeviceTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.usbDeviceTrigger != nil }
    }

    private static func bluetoothDeviceRules(in profile: GestureProfile,
                                             frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.bluetoothDeviceTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.bluetoothDeviceTrigger != nil }
    }

    private static func bleProximityRules(in profile: GestureProfile,
                                          frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.bleProximityTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.bleProximityTrigger != nil }
    }

    private static func distributedNotificationRules(in profile: GestureProfile,
                                                     frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.distributedNotificationTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.distributedNotificationTrigger != nil }
    }

    private static func fileChangeRules(in profile: GestureProfile,
                                        frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.fileChangeTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.fileChangeTrigger != nil }
    }

    private static func inputSourceRules(in profile: GestureProfile,
                                         frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.inputSourceTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.inputSourceTrigger != nil }
    }

    private static func didOpenURLRules(in profile: GestureProfile,
                                        frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.didOpenURLTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.didOpenURLTrigger != nil }
    }

    private static func dataTriggerRules(in profile: GestureProfile,
                                         frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.dataTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.dataTrigger != nil }
    }

    private static func variableTriggerRules(in profile: GestureProfile,
                                             frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.variableTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.variableTrigger != nil }
    }

    private static func audioDeviceRules(in profile: GestureProfile,
                                         frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.audioDeviceTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.audioDeviceTrigger != nil }
    }

    private static func powerModeRules(in profile: GestureProfile,
                                       frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.powerModeTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.powerModeTrigger != nil }
    }

    private static func notificationTriggerRules(in profile: GestureProfile,
                                                 frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.notificationTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.notificationTrigger != nil }
    }

    private static func scriptConditionTriggerRules(in profile: GestureProfile,
                                                    frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.scriptConditionTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.scriptConditionTrigger != nil }
    }

    private static func dateTimeTriggerRules(in profile: GestureProfile,
                                             frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.dateTimeTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.dateTimeTrigger != nil }
    }

    private static func machineTriggerRules(in profile: GestureProfile,
                                            frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.machineTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.machineTrigger != nil }
    }

    private static func conditionalActivationTriggerRules(in profile: GestureProfile,
                                                          frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.conditionalActivationTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.conditionalActivationTrigger != nil }
    }

    private static func bttMobileTriggerRules(in profile: GestureProfile,
                                              frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.bttMobileTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.bttMobileTrigger != nil }
    }

    private static func dockIconTriggerRules(in profile: GestureProfile,
                                             frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.dockIconTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.dockIconTrigger != nil }
    }

    private static func finderContextMenuTriggerRules(in profile: GestureProfile,
                                                      frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.finderContextMenuTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.finderContextMenuTrigger != nil }
    }

    private static func inputTextTriggerRules(in profile: GestureProfile,
                                              frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.inputTextTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.inputTextTrigger != nil }
    }

    private static func logitechCraftCrownRules(in profile: GestureProfile,
                                                frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.logitechCraftCrownTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.logitechCraftCrownTrigger != nil }
    }

    private static func triggerPluginRules(in profile: GestureProfile,
                                           frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.triggerPlugin != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.triggerPlugin != nil }
    }

    private static func aiTriggerRules(in profile: GestureProfile,
                                       frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.aiTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.aiTrigger != nil }
    }

    private static func namedTriggerRules(in profile: GestureProfile,
                                          frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.namedTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.namedTrigger != nil }
    }

    private static func menuBarIconTriggerRules(in profile: GestureProfile,
                                                frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.menuBarIconTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.menuBarIconTrigger != nil }
    }

    private static func surfaceItemTriggerRules(in profile: GestureProfile,
                                                frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.surfaceItemTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.surfaceItemTrigger != nil }
    }

    private static func streamDeckRules(in profile: GestureProfile,
                                        frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.streamDeckTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.streamDeckTrigger != nil }
    }

    private static func midiRules(in profile: GestureProfile,
                                  frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.midiTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.midiTrigger != nil }
    }

    private static func genericDeviceRules(in profile: GestureProfile,
                                           frontmostBundleID: String?) -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.appBundleID == frontmostBundleID && $0.configuration?.genericDeviceTrigger != nil }
            + profile.rules.filter { $0.isEnabled && $0.appBundleID == "BT.G" && $0.configuration?.genericDeviceTrigger != nil }
    }

    @discardableResult
    static func executeConfiguredGesture(
        _ gesture: GestureKind,
        mouseButtonNumber: Int? = nil,
        device: TouchDeviceKind? = nil
    ) -> Bool {
        let frontmost = frontmostBundleID
        guard
            let rule = currentGestureProfile.matchingRule(
                for: gesture,
                frontmostBundleID: frontmost,
                activeModifiers: ModifierKey.active,
                mouseButtonNumber: mouseButtonNumber,
                device: device)
        else {
            return false
        }
        log(
            "Gesture recognized source=eventTap gesture=\(gesture.rawValue) frontmost=\(frontmost ?? "nil") matchedApp=\(rule.appBundleID) matchedName=\(rule.appName) ruleID=\(rule.id) action=\(rule.action.displayName)"
        )
        GestureActionExecutor.execute(rule.action)
        return true
    }

    static func executeConfiguredGesture(_ gesture: GestureKind, mouseButtonNumbers: [Int]) -> Bool {
        let frontmost = frontmostBundleID
        guard let rule = currentGestureProfile.matchingRule(for: gesture,
                                                            frontmostBundleID: frontmost,
                                                            activeModifiers: ModifierKey.active,
                                                            mouseButtonNumbers: mouseButtonNumbers) else {
            return false
        }
        log("Gesture recognized source=eventTap gesture=\(gesture.rawValue) frontmost=\(frontmost ?? "nil") matchedApp=\(rule.appBundleID) matchedName=\(rule.appName) ruleID=\(rule.id) action=\(rule.action.displayName)")
        GestureActionExecutor.execute(rule.action)
        return true
    }

    fileprivate static var frontmostBundleID: String? {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }
}

private func scaleScrollAxis(_ event: CGEvent,
                              delta: CGEventField, pt: CGEventField, fix: CGEventField,
                              speed: Double, continuous: Bool) {
    if !continuous {
        let raw = event.getIntegerValueField(delta)
        guard let scaled = EventTapService.discreteScrollDelta(Double(raw) * speed) else { return }
        event.setIntegerValueField(delta, value: scaled)
    }
    let ptVal = event.getDoubleValueField(pt)
    event.setDoubleValueField(pt, value: ptVal * speed)
    if !continuous {
        let fixVal = event.getDoubleValueField(fix)
        event.setDoubleValueField(fix, value: fixVal * speed)
    }
}

private func setScrollAxis(_ event: CGEvent,
                           delta: CGEventField, pt: CGEventField, fix: CGEventField,
                           value: Double, continuous: Bool) {
    guard let discrete = EventTapService.discreteScrollDelta(value) else { return }
    event.setDoubleValueField(pt, value: value)
    if !continuous {
        event.setIntegerValueField(delta, value: discrete)
        event.setDoubleValueField(fix, value: value)
    }
}

private func eventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        MainActor.assumeIsolated {
            MultitouchGestureService.shared.typing = TypingActivity()
            MultitouchGestureService.shared.resetClickTracking()
        }
    }
    if type == .tapDisabledByTimeout {
        EventTapService.reenableEventTap(reason: "timeout")
        return nil
    }

    if type == .tapDisabledByUserInput {
        EventTapService.reenableEventTap(reason: "user input")
        return nil
    }

    if type == .keyDown || type == .keyUp || type == .flagsChanged {
        if GestureActionExecutor.isSyntheticKeyboardEvent(event) {
            return Unmanaged.passUnretained(event)
        }
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        // このタップはメインの RunLoop に登録され、リマップ・消費より先に物理入力を確認する。
        let sourcePID = event.getIntegerValueField(.eventSourceUnixProcessID)
        let sourceState = event.getIntegerValueField(.eventSourceStateID)
        let isRepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        MainActor.assumeIsolated {
            MultitouchGestureService.shared.typing.observe(
                type: type, keyCode: keyCode, sourcePID: sourcePID, sourceState: sourceState,
                isRepeat: isRepeat, time: ProcessInfo.processInfo.systemUptime)
        }
        if let input = EventTapService.keyboardInputEvent(type: type,
                                                          keyCode: keyCode,
                                                          flags: event.flags,
                                                          time: event.seconds) {
            if let remap = EventTapService.keyRemapPlan(event: input,
                                                        profile: currentGestureProfile,
                                                        frontmostBundleID: EventTapService.frontmostBundleID) {
                EventTapService.log("Key remap: \(input.key.displayName) -> \(remap.key.displayName)")
                postRemappedKey(remap)
                return nil
            }
            if let plan = EventTapService.keyboardTriggerPlan(
                event: input,
                profile: currentGestureProfile,
                frontmostBundleID: EventTapService.frontmostBundleID,
                keyboardShortcutRecognizer: &keyboardShortcutRecognizer,
                keySequenceRecognizer: &keySequenceRecognizer)
            {
                EventTapService.log("Keyboard trigger recognized: \(input.key.displayName) -> \(plan.action.displayName)")
                GestureActionExecutor.execute(plan.action)
                return plan.consumeOriginalEvent ? nil : Unmanaged.passUnretained(event)
            }
        }
    }

    if GestureActionExecutor.isSyntheticMouseEvent(event) {
        return Unmanaged.passUnretained(event)
    }

    if type == .leftMouseDown || type == .leftMouseDragged || type == .leftMouseUp {
        // メインRunLoop上で同期的に使用する。コールバックを越えて保持するのはイベントのコピーだけ。
        nonisolated(unsafe) let input = event
        nonisolated(unsafe) let tap = proxy
        if MainActor.assumeIsolated({
            MultitouchGestureService.shared.filterClick(input) { $0.tapPostEvent(tap) }
        }) { return nil }
    }

    if type == .leftMouseUp || type == .rightMouseUp || type == .otherMouseUp {
        let button = normalMouseButtonNumber(type: type, event: event)
        let downTime = normalMouseDownTime.removeValue(forKey: button)
        normalMouseDragStart[button] = nil
        normalMouseDragFired.remove(button)
        normalMouseLongPressFired.remove(button)
        if let downTime {
            let duration = event.seconds - downTime
            for gesture in EventTapService.normalMouseReleaseGestures(holdDuration: duration)
            where EventTapService.executeConfiguredGesture(gesture, mouseButtonNumber: button) {
                return nil
            }
        }
        if suppressedNormalMouseUpButtons.remove(button) != nil {
            return nil
        }
    }

    if type == .leftMouseDown || type == .rightMouseDown || type == .otherMouseDown {
        let button = normalMouseButtonNumber(type: type, event: event)
        let clickCount = Int(event.getIntegerValueField(.mouseEventClickState))
        let frame = screenFrame(containing: event.location)
        if let action = EventTapService.notchPointerAction(location: event.location,
                                                           notchRect: notchRect(in: frame),
                                                           menuBarRect: menuBarRect(in: frame),
                                                           buttonNumber: button,
                                                           clickCount: clickCount,
                                                           profile: currentGestureProfile,
                                                           frontmostBundleID: EventTapService.frontmostBundleID,
                                                           recognizer: nil) {
            EventTapService.log("Notch trigger recognized -> \(action.displayName)")
            GestureActionExecutor.execute(action)
            return nil
        }
        if let target = windowPointerTarget(at: event.location),
           let action = EventTapService.windowPointerAction(target: target,
                                                            buttonNumber: button,
                                                            clickCount: clickCount,
                                                            profile: currentGestureProfile,
                                                            frontmostBundleID: EventTapService.frontmostBundleID) {
            EventTapService.log("Window pointer trigger recognized: \(target.rawValue) -> \(action.displayName)")
            GestureActionExecutor.execute(action)
            return nil
        }
        normalMouseDownTime[button] = event.seconds
        normalMouseDragStart[button] = event.location
        normalMouseDragFired.remove(button)
        normalMouseLongPressFired.remove(button)
        scheduleNormalMouseLongPress(button: button, downTime: event.seconds)
        if let buttons = EventTapService.normalMouseButtonComboNumbers(pressedButtons: normalMouseDownTime),
           EventTapService.executeConfiguredGesture(.normalMouseButtonCombo, mouseButtonNumbers: buttons) {
            suppressedNormalMouseUpButtons.formUnion(buttons)
            return nil
        }
        if let gesture = EventTapService.normalMouseButtonGesture(buttonNumber: button, clickCount: clickCount),
           EventTapService.executeConfiguredGesture(gesture, mouseButtonNumber: button) {
            suppressedNormalMouseUpButtons.insert(button)
            return nil
        }
    }

    if type == .leftMouseDragged || type == .rightMouseDragged || type == .otherMouseDragged {
        let button = normalMouseButtonNumber(type: type, event: event)
        guard let start = normalMouseDragStart[button] else { return Unmanaged.passUnretained(event) }
        let dx = event.location.x - start.x
        let dy = event.location.y - start.y
        if let continuous = EventTapService.normalMouseDragGesture(dx: dx, dy: dy, continuous: true),
           EventTapService.executeConfiguredGesture(continuous, mouseButtonNumber: button) {
            normalMouseDownTime[button] = nil
            return nil
        }
        if !normalMouseDragFired.contains(button),
           let gesture = EventTapService.normalMouseDragGesture(dx: dx, dy: dy, continuous: false),
           EventTapService.executeConfiguredGesture(gesture, mouseButtonNumber: button) {
            normalMouseDragFired.insert(button)
            normalMouseDownTime[button] = nil
            return nil
        }
    }

    if type == .scrollWheel {
        if isSyntheticScroll { return Unmanaged.passUnretained(event) }

        let isContinuous = event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0
        let frontmostBundleID = EventTapService.frontmostBundleID
        var deltaY = scrollDelta(event, point: .scrollWheelEventPointDeltaAxis1, discrete: .scrollWheelEventDeltaAxis1)
        var deltaX = scrollDelta(event, point: .scrollWheelEventPointDeltaAxis2, discrete: .scrollWheelEventDeltaAxis2)
        if currentProfileHasTouchScrollRules,
            let evidence = MultitouchGestureService.currentTouchScrollEvidence(at: event.seconds)
        {
            let input = TouchScrollInput(
                evidence: evidence,
                eventTime: event.seconds,
                isContinuous: isContinuous,
                momentumPhase: event.getIntegerValueField(.scrollWheelEventMomentumPhase),
                scrollPhase: event.getIntegerValueField(.scrollWheelEventScrollPhase),
                frontmostBundleID: frontmostBundleID,
                nativeDeltaX: deltaX,
                nativeDeltaY: deltaY)
            let gesture = EventTapService.touchScrollGesture(device: evidence.device, deltaY: deltaY)
            if let gesture,
                EventTapService.shouldDispatchTouchScroll(input, firedSessionID: touchScrollFiredSessionID),
                let rule = EventTapService.touchScrollRule(
                    for: gesture,
                    profile: currentGestureProfile,
                    frontmostBundleID: frontmostBundleID,
                    device: evidence.device,
                    activeModifiers: EventTapService.activeModifiers(for: event.flags))
            {
                GestureActionExecutor.execute(rule.action)
                MainActor.assumeIsolated { FingerGlow.shared.show(gesture, device: evidence.device) }
                touchScrollFiredSessionID = evidence.sessionID
                return nil
            }
        }
        guard let modified = EventTapService.modifiedScrollDelta(deltaX: deltaX, deltaY: deltaY,
                                                                 isContinuous: isContinuous, time: event.seconds,
                                                                 profile: currentGestureProfile,
                frontmostBundleID: frontmostBundleID,
                                                                 activeModifiers: ModifierKey.active) else {
            return nil
        }
        if modified.x != deltaX || modified.y != deltaY {
            deltaX = modified.x
            deltaY = modified.y
            setScrollAxis(event, delta: .scrollWheelEventDeltaAxis1,
                          pt: .scrollWheelEventPointDeltaAxis1,
                          fix: .scrollWheelEventFixedPtDeltaAxis1,
                          value: deltaY,
                          continuous: isContinuous)
            setScrollAxis(event, delta: .scrollWheelEventDeltaAxis2,
                          pt: .scrollWheelEventPointDeltaAxis2,
                          fix: .scrollWheelEventFixedPtDeltaAxis2,
                          value: deltaX,
                          continuous: isContinuous)
        }
        let sequenceFired = EventTapService.normalMouseScrollSequenceHasFired(
            alreadyFired: normalMouseFirstScrollFired,
            lastScrollTime: normalMouseLastScrollTime,
            currentTime: event.seconds
        )
        let scrollButton = EventTapService.normalMouseScrollButtonNumber(pressedButtons: normalMouseDownTime)
        if let first = EventTapService.normalMouseFirstScrollGesture(deltaX: deltaX, deltaY: deltaY,
                                                                     alreadyFired: sequenceFired),
           EventTapService.executeConfiguredGesture(first, mouseButtonNumber: scrollButton) {
            normalMouseFirstScrollFired = true
            normalMouseLastScrollTime = event.seconds
            return nil
        }
        if let gesture = EventTapService.normalMouseScrollGesture(deltaX: deltaX, deltaY: deltaY),
           EventTapService.executeConfiguredGesture(gesture, mouseButtonNumber: scrollButton) {
            normalMouseFirstScrollFired = true
            normalMouseLastScrollTime = event.seconds
            return nil
        }
        if max(abs(deltaX), abs(deltaY)) > 0 {
            normalMouseFirstScrollFired = true
            normalMouseLastScrollTime = event.seconds
        }

        let speedV = currentScrollSpeedV
        let speedH = currentScrollSpeedH
        if speedV == 1.0 && speedH == 1.0 { return Unmanaged.passUnretained(event) }

        if speedV != 1.0 {
            scaleScrollAxis(event, delta: .scrollWheelEventDeltaAxis1,
                            pt: .scrollWheelEventPointDeltaAxis1,
                            fix: .scrollWheelEventFixedPtDeltaAxis1, speed: speedV,
                            continuous: isContinuous)
        }
        if speedH != 1.0 {
            scaleScrollAxis(event, delta: .scrollWheelEventDeltaAxis2,
                            pt: .scrollWheelEventPointDeltaAxis2,
                            fix: .scrollWheelEventFixedPtDeltaAxis2, speed: speedH,
                            continuous: isContinuous)
        }

        isSyntheticScroll = true
        event.tapPostEvent(proxy)
        isSyntheticScroll = false

        return nil // consume original
    }

    let pointerLocation = event.location

    // カーソル速度はトラックパッドの指の座標から TrackpadPointerService が適用する。
    // ここでは「macOS がトラックパッドでポインタを動かしている最中か」の判定だけ行う
    if isPointerMove(type),
       EventTapService.isTrackpadPointerEvent(subtype: event.getIntegerValueField(.mouseEventSubtype)) {
        TrackpadPointerService.noteTrackpadPointerEvent()
    }

    if isPointerMove(type), currentProfileHasPointerMoveRules {
        let frontmostBundleID = EventTapService.frontmostBundleID
        let frame = screenFrame(containing: pointerLocation)

        if currentProfileHasNotchPointerRules,
           let action = EventTapService.notchPointerMoveAction(location: pointerLocation,
                                                               notchRect: notchRect(in: frame),
                                                               menuBarRect: menuBarRect(in: frame),
                                                               profile: currentGestureProfile,
                                                               frontmostBundleID: frontmostBundleID,
                                                               recognizer: &notchPointerRecognizer) {
            EventTapService.log("Notch trigger recognized -> \(action.displayName)")
            GestureActionExecutor.execute(action)
        }

        if currentProfileHasScreenPointerRules,
           let action = EventTapService.screenPointerAction(location: pointerLocation,
                                                            screenFrame: frame,
                                                            time: event.seconds,
                                                            isDragging: !normalMouseDownTime.isEmpty,
                                                            profile: currentGestureProfile,
                                                            frontmostBundleID: frontmostBundleID,
                                                            recognizer: &screenPointerRecognizer) {
            EventTapService.log("Screen pointer trigger recognized -> \(action.displayName)")
            GestureActionExecutor.execute(action)
        }
    }

    return Unmanaged.passUnretained(event)
}

private func postRemappedKey(_ plan: KeyRemapPlan) {
    GestureActionExecutor.makeSyntheticKeyboardEvent(
        key: plan.key,
        keyDown: plan.phase == .down,
        flags: [])?.post(tap: .cghidEventTap)
}

private func scrollDelta(_ event: CGEvent, point: CGEventField, discrete: CGEventField) -> Double {
    let pointDelta = event.getDoubleValueField(point)
    return pointDelta != 0 ? pointDelta : Double(event.getIntegerValueField(discrete))
}

private func normalMouseButtonNumber(type: CGEventType, event: CGEvent) -> Int {
    switch type {
    case .leftMouseDown, .leftMouseUp, .leftMouseDragged: 0
    case .rightMouseDown, .rightMouseUp, .rightMouseDragged: 1
    default: Int(event.getIntegerValueField(.mouseEventButtonNumber))
    }
}

private func windowPointerTarget(at point: CGPoint) -> WindowPointerTarget? {
    let systemWide = AXUIElementCreateSystemWide()
    var element: AXUIElement?
    guard AXUIElementCopyElementAtPosition(systemWide, Float(point.x), Float(point.y), &element) == .success,
          let element else { return nil }
    return WindowPointerTarget(role: axString(element, kAXRoleAttribute),
                               subrole: axString(element, kAXSubroleAttribute),
                               title: axString(element, kAXTitleAttribute))
}

private func axString(_ element: AXUIElement, _ attribute: String) -> String? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
    return value as? String
}

private func isPointerMove(_ type: CGEventType) -> Bool {
    type == .mouseMoved || type == .leftMouseDragged || type == .rightMouseDragged || type == .otherMouseDragged
}

func activeDisplayBounds() -> [CGRect] {
    var count: UInt32 = 0
    guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else {
        return [CGDisplayBounds(CGMainDisplayID())]
    }
    var displays = [CGDirectDisplayID](repeating: 0, count: Int(count))
    guard CGGetActiveDisplayList(count, &displays, &count) == .success else {
        return [CGDisplayBounds(CGMainDisplayID())]
    }
    return displays.prefix(Int(count)).map(CGDisplayBounds)
}

private func screenFrame(containing point: CGPoint) -> CGRect {
    activeDisplayBounds().first { $0.insetBy(dx: -4, dy: -4).contains(point) }
        ?? CGDisplayBounds(CGMainDisplayID())
}

private func notchRect(in screenFrame: CGRect) -> CGRect {
    let width = min(210.0, screenFrame.width * 0.22)
    return CGRect(x: screenFrame.midX - width / 2, y: screenFrame.minY, width: width, height: 36)
}

private func menuBarRect(in screenFrame: CGRect) -> CGRect {
    CGRect(x: screenFrame.minX, y: screenFrame.minY, width: screenFrame.width, height: 36)
}

private func scheduleNormalMouseLongPress(button: Int, downTime: TimeInterval) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) {
        guard normalMouseDownTime[button] == downTime,
              let gesture = EventTapService.normalMouseLongPressGesture(
                  holdDuration: 0.50,
                  alreadyFired: normalMouseLongPressFired.contains(button)
              ),
              EventTapService.executeConfiguredGesture(gesture, mouseButtonNumber: button)
        else { return }
        normalMouseLongPressFired.insert(button)
    }
}

private extension GestureProfile {
    func firstKeyboardRule(gesture: GestureKind,
                           frontmostBundleID: String?,
                           matching predicate: (GestureRule) -> Bool) -> GestureRule? {
        if let rule = firstKeyboardRule(gesture: gesture, appBundleID: frontmostBundleID, matching: predicate) {
            return rule
        }
        return firstKeyboardRule(gesture: gesture, appBundleID: "BT.G", matching: predicate)
    }

    private func firstKeyboardRule(gesture: GestureKind,
                                   appBundleID: String?,
                                   matching predicate: (GestureRule) -> Bool) -> GestureRule? {
        rules.first { rule in
            rule.isEnabled &&
                rule.gesture == gesture &&
                rule.appBundleID == appBundleID &&
                predicate(rule)
        }
    }
}

private let machTimestampToSeconds: Double = {
    var info = mach_timebase_info_data_t()
    mach_timebase_info(&info)
    guard info.denom != 0 else { return 1e-9 }
    return Double(info.numer) / Double(info.denom) / 1_000_000_000
}()

extension CGEvent {
    var seconds: TimeInterval {
        TimeInterval(timestamp) * machTimestampToSeconds
    }

    static func timestamp(forSeconds seconds: TimeInterval) -> CGEventTimestamp {
        CGEventTimestamp((seconds / machTimestampToSeconds).rounded())
    }
}
