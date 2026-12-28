public enum StreamDeckInput: Codable, Hashable, Sendable {
    case button
    case touchLCD
    case dialRotateLeft(Int)
    case dialRotateRight(Int)
    case dialPress(Int)
    case dialDoublePress(Int)
    case dockSwipeToLeftHalf
    case dockSwipeToRightHalf
}

public enum StreamDeckPhase: String, Codable, Hashable, Sendable {
    case standard
    case release
    case longPress
}

public struct StreamDeckEvent: Codable, Hashable, Sendable {
    public var input: StreamDeckInput
    public var phase: StreamDeckPhase
    public var uuid: String?
    public var name: String?
    public var deviceSerial: String?
    public var row: Int?
    public var column: Int?
    public var payload: [String: String]

    public init(input: StreamDeckInput,
                phase: StreamDeckPhase = .standard,
                uuid: String? = nil,
                name: String? = nil,
                deviceSerial: String? = nil,
                row: Int? = nil,
                column: Int? = nil,
                payload: [String: String] = [:]) {
        self.input = input
        self.phase = phase
        self.uuid = uuid
        self.name = name
        self.deviceSerial = deviceSerial
        self.row = row
        self.column = column
        self.payload = payload
    }
}

public struct StreamDeckTrigger: Codable, Hashable, Sendable {
    public var gesture: GestureKind
    public var phase: StreamDeckPhase
    public var uuid: String?
    public var name: String?
    public var deviceSerial: String?
    public var row: Int?
    public var column: Int?

    public init(gesture: GestureKind,
                phase: StreamDeckPhase = .standard,
                uuid: String? = nil,
                name: String? = nil,
                deviceSerial: String? = nil,
                row: Int? = nil,
                column: Int? = nil) {
        self.gesture = gesture
        self.phase = phase
        self.uuid = uuid
        self.name = name
        self.deviceSerial = deviceSerial
        self.row = row
        self.column = column
    }
}

public struct StreamDeckRecognizer: Sendable {
    public init() {}

    public func gesture(for input: StreamDeckInput) -> GestureKind? {
        switch input {
        case .button: .streamDeckButton
        case .touchLCD: .streamDeckTouchLCD
        case .dialRotateLeft(let index): Self.dial(index, [.streamDeckDial1RotateLeft, .streamDeckDial2RotateLeft, .streamDeckDial3RotateLeft, .streamDeckDial4RotateLeft])
        case .dialRotateRight(let index): Self.dial(index, [.streamDeckDial1RotateRight, .streamDeckDial2RotateRight, .streamDeckDial3RotateRight, .streamDeckDial4RotateRight])
        case .dialPress(let index): Self.dial(index, [.streamDeckDial1Press, .streamDeckDial2Press, .streamDeckDial3Press, .streamDeckDial4Press])
        case .dialDoublePress(let index): Self.dial(index, [.streamDeckDial1DoublePress, .streamDeckDial2DoublePress, .streamDeckDial3DoublePress, .streamDeckDial4DoublePress])
        case .dockSwipeToLeftHalf: .streamDeckDockSwipeToLeftHalf
        case .dockSwipeToRightHalf: .streamDeckDockSwipeToRightHalf
        }
    }

    public func recognize(_ event: StreamDeckEvent, trigger: StreamDeckTrigger) -> Bool {
        guard gesture(for: event.input) == trigger.gesture,
              event.phase == trigger.phase,
              matches(trigger.uuid, event.uuid),
              matches(trigger.name, event.name),
              matches(trigger.deviceSerial, event.deviceSerial),
              trigger.row.map({ $0 == event.row }) ?? true,
              trigger.column.map({ $0 == event.column }) ?? true else { return false }
        return true
    }

    private static func dial(_ index: Int, _ gestures: [GestureKind]) -> GestureKind? {
        (1...gestures.count).contains(index) ? gestures[index - 1] : nil
    }

    private func matches(_ expected: String?, _ actual: String?) -> Bool {
        guard let expected = nonEmpty(expected), expected != "*" else { return true }
        return actual == expected
    }

    private func nonEmpty(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }
}
