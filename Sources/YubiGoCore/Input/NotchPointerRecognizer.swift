import CoreGraphics

public enum NotchPointerKind: String, Codable, Hashable, Sendable {
    case click
    case doubleClick
    case rightClick
    case moveToNotch
    case moveAwayFromNotch
    case moveAwayFromNotchAndMenubar
}

public struct NotchPointerTrigger: Codable, Hashable, Sendable {
    public var kind: NotchPointerKind

    public init(kind: NotchPointerKind) {
        self.kind = kind
    }
}

public struct NotchPointerRecognizer: Sendable {
    private var wasInNotch = false
    private var wasInNotchOrMenubar = false

    public init() {}

    public func recognize(location: CGPoint,
                          notchRect: CGRect,
                          menuBarRect: CGRect,
                          buttonNumber: Int,
                          clickCount: Int,
                          trigger: NotchPointerTrigger) -> Bool {
        guard notchRect.contains(location) else { return false }
        return switch trigger.kind {
        case .click: buttonNumber == 0 && clickCount == 1
        case .doubleClick: buttonNumber == 0 && clickCount >= 2
        case .rightClick: buttonNumber == 1
        default: false
        }
    }

    public mutating func recognizedTriggers(location: CGPoint,
                                            notchRect: CGRect,
                                            menuBarRect: CGRect,
                                            triggers: [NotchPointerTrigger]) -> [NotchPointerTrigger] {
        let inNotch = notchRect.contains(location)
        let inNotchOrMenubar = inNotch || menuBarRect.contains(location)
        defer {
            wasInNotch = inNotch
            wasInNotchOrMenubar = inNotchOrMenubar
        }
        return triggers.filter {
            switch $0.kind {
            case .moveToNotch: inNotch && !wasInNotch
            case .moveAwayFromNotch: !inNotch && wasInNotch
            case .moveAwayFromNotchAndMenubar: !inNotchOrMenubar && wasInNotchOrMenubar
            default: false
            }
        }
    }
}
