import Foundation

public struct ScrollEventDelta: Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var isContinuous: Bool
    public var time: TimeInterval

    public init(x: Double, y: Double, isContinuous: Bool, time: TimeInterval) {
        self.x = x
        self.y = y
        self.isContinuous = isContinuous
        self.time = time
    }
}

public enum ScrollModifier: Codable, Hashable, Sendable {
    case speed(horizontal: Double, vertical: Double)
    case blockHorizontal
    case blockVertical
    case acceleration(horizontalStrength: Double, verticalStrength: Double)
    case reverse(horizontal: Bool, vertical: Bool)
    case swapAxes
    case dominantAxis(threshold: Double)
    case deadZone(horizontal: Double, vertical: Double)
    case debounce(seconds: TimeInterval)
    case clamp(maxHorizontal: Double, maxVertical: Double)
    case fixedTick(horizontal: Double, vertical: Double)
}

public struct ScrollModifierPipeline: Sendable {
    private let modifiers: [ScrollModifier]
    private var lastAcceptedTime: TimeInterval?

    public init(_ modifiers: [ScrollModifier]) {
        self.modifiers = modifiers
    }

    public mutating func apply(_ input: ScrollEventDelta) -> ScrollEventDelta? {
        var output = input
        for modifier in modifiers {
            switch modifier {
            case .speed(let horizontal, let vertical):
                output.x *= horizontal
                output.y *= vertical
            case .blockHorizontal:
                output.x = 0
            case .blockVertical:
                output.y = 0
            case .acceleration(let horizontal, let vertical):
                output.x = Self.accelerate(output.x, strength: horizontal)
                output.y = Self.accelerate(output.y, strength: vertical)
            case .reverse(let horizontal, let vertical):
                if horizontal { output.x *= -1 }
                if vertical { output.y *= -1 }
            case .swapAxes:
                (output.x, output.y) = (output.y, output.x)
            case .dominantAxis(let threshold):
                let threshold = max(threshold, 1)
                if abs(output.x) >= abs(output.y) * threshold { output.y = 0 }
                if abs(output.y) >= abs(output.x) * threshold { output.x = 0 }
            case .deadZone(let horizontal, let vertical):
                if abs(output.x) < horizontal { output.x = 0 }
                if abs(output.y) < vertical { output.y = 0 }
            case .debounce(let seconds):
                if let lastAcceptedTime, output.time - lastAcceptedTime < seconds { return nil }
                lastAcceptedTime = output.time
            case .clamp(let maxHorizontal, let maxVertical):
                output.x = Self.clamp(output.x, limit: maxHorizontal)
                output.y = Self.clamp(output.y, limit: maxVertical)
            case .fixedTick(let horizontal, let vertical):
                guard !output.isContinuous else { break }
                output.x = Self.fixedTick(output.x, pixels: horizontal)
                output.y = Self.fixedTick(output.y, pixels: vertical)
            }
        }
        return output.x == 0 && output.y == 0 ? nil : output
    }

    private static func accelerate(_ value: Double, strength: Double) -> Double {
        value * (1 + strength * sqrt(abs(value) / 4))
    }

    private static func clamp(_ value: Double, limit: Double) -> Double {
        guard limit > 0 else { return value }
        return min(max(value, -limit), limit)
    }

    private static func fixedTick(_ value: Double, pixels: Double) -> Double {
        value == 0 ? 0 : (value > 0 ? pixels : -pixels)
    }
}

public struct ScrollModifierRule: Codable, Hashable, Sendable {
    public var appName: String
    public var appBundleID: String
    public var modifier: ScrollModifier
    public var requiredModifiers: Set<ModifierKey>
    public var isEnabled: Bool

    public init(appName: String,
                appBundleID: String,
                modifier: ScrollModifier,
                requiredModifiers: Set<ModifierKey> = [],
                isEnabled: Bool = true) {
        self.appName = appName
        self.appBundleID = appBundleID
        self.modifier = modifier
        self.requiredModifiers = requiredModifiers
        self.isEnabled = isEnabled
    }

    func matches(bundleID: String?, activeModifiers: Set<ModifierKey>) -> Bool {
        isEnabled &&
        (appBundleID == "BT.G" || appBundleID == bundleID) &&
        requiredModifiers.isSubset(of: activeModifiers)
    }
}
