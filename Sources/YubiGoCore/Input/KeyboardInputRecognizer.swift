public enum KeyPhase: String, Codable, Hashable, Sendable {
    case down
    case up
}

public struct KeyboardInputEvent: Equatable, Sendable {
    public var key: ShortcutKey
    public var phase: KeyPhase
    public var time: Double

    public init(key: ShortcutKey, phase: KeyPhase, time: Double) {
        self.key = key
        self.phase = phase
        self.time = time
    }
}

public struct KeyboardShortcutTrigger: Codable, Hashable, Sendable {
    public var keys: Set<ShortcutKey>
    public var triggerOnDown: Bool
    public var minHoldTime: Double?
    public var maxHoldTime: Double?

    public init(keys: Set<ShortcutKey>,
                triggerOnDown: Bool = true,
                minHoldTime: Double? = nil,
                maxHoldTime: Double? = nil) {
        self.keys = keys
        self.triggerOnDown = triggerOnDown
        self.minHoldTime = minHoldTime
        self.maxHoldTime = maxHoldTime
    }
}

public struct KeySequenceTrigger: Codable, Hashable, Sendable {
    public var keys: [ShortcutKey]
    public var deleteTypedCharacters: Int

    public init(keys: [ShortcutKey], deleteTypedCharacters: Int = 0) {
        self.keys = keys
        self.deleteTypedCharacters = deleteTypedCharacters
    }
}

public struct KeyRemapTrigger: Codable, Hashable, Sendable {
    public var from: ShortcutKey
    public var to: ShortcutKey
    public var keyboardIdentifier: String?

    public init(from: ShortcutKey, to: ShortcutKey, keyboardIdentifier: String? = nil) {
        self.from = from
        self.to = to
        self.keyboardIdentifier = keyboardIdentifier
    }
}

public struct KeyboardShortcutRecognizer: Sendable {
    private var active = Set<ShortcutKey>()
    private var downTimes = [ShortcutKey: Double]()
    private var fired = Set<KeyboardShortcutTrigger>()

    public init() {}

    public mutating func update(_ event: KeyboardInputEvent, trigger: KeyboardShortcutTrigger) -> Bool {
        switch event.phase {
        case .down:
            active.insert(event.key)
            downTimes[event.key] = event.time
            guard trigger.triggerOnDown, trigger.keys.isSubset(of: active), !fired.contains(trigger),
                  trigger.minHoldTime == nil else { return false }
            fired.insert(trigger)
            return true
        case .up:
            defer {
                active.remove(event.key)
                downTimes[event.key] = nil
                if trigger.keys.contains(event.key) { fired.remove(trigger) }
            }
            guard !trigger.triggerOnDown, trigger.keys.isSubset(of: active),
                  let started = downTimes[event.key] else { return false }
            let duration = event.time - started
            if let min = trigger.minHoldTime, duration < min { return false }
            if let max = trigger.maxHoldTime, duration > max { return false }
            return true
        }
    }
}

public struct KeySequenceRecognizer: Sendable {
    private var buffer = [ShortcutKey]()
    private let maxLength: Int

    public init(maxLength: Int = 32) {
        self.maxLength = maxLength
    }

    public mutating func update(_ event: KeyboardInputEvent) {
        guard event.phase == .down else { return }
        buffer.append(event.key)
        if buffer.count > maxLength { buffer.removeFirst(buffer.count - maxLength) }
    }

    public func matches(_ trigger: KeySequenceTrigger) -> Bool {
        !trigger.keys.isEmpty && buffer.suffix(trigger.keys.count).elementsEqual(trigger.keys)
    }

    public mutating func update(_ event: KeyboardInputEvent, trigger: KeySequenceTrigger) -> Bool {
        update(event)
        return matches(trigger)
    }
}
