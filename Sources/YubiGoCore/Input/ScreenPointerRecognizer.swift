import CoreGraphics

public enum ScreenPointerTarget: String, Codable, Hashable, Sendable {
    case topLeftCorner
    case topRightCorner
    case bottomLeftCorner
    case bottomRightCorner
    case leftEdge
    case rightEdge
    case topEdge
    case bottomEdge
}

public enum ScreenPointerPhase: String, Codable, Hashable, Sendable {
    case enter
    case leave
}

public struct ScreenPointerTrigger: Codable, Hashable, Sendable {
    public var target: ScreenPointerTarget
    public var phase: ScreenPointerPhase
    public var repeatDelay: Double
    public var allowDragging: Bool

    public init(target: ScreenPointerTarget,
                phase: ScreenPointerPhase,
                repeatDelay: Double = 0,
                allowDragging: Bool = false) {
        self.target = target
        self.phase = phase
        self.repeatDelay = max(repeatDelay, 0)
        self.allowDragging = allowDragging
    }
}

public struct ScreenPointerRecognizer: Sendable {
    private var previousInside = [ScreenPointerTarget: Bool]()
    private var pendingSince = [ScreenPointerTrigger: Double]()
    private var fired = Set<ScreenPointerTrigger>()
    private let threshold: Double

    public init(threshold: Double = 4) {
        self.threshold = threshold
    }

    public mutating func recognize(location: CGPoint,
                                   screenFrame: CGRect,
                                   time: Double,
                                   isDragging: Bool,
                                   trigger: ScreenPointerTrigger) -> Bool {
        !recognizedTriggers(location: location,
                            screenFrame: screenFrame,
                            time: time,
                            isDragging: isDragging,
                            triggers: [trigger]).isEmpty
    }

    public mutating func recognizedTriggers(location: CGPoint,
                                            screenFrame: CGRect,
                                            time: Double,
                                            isDragging: Bool,
                                            triggers: [ScreenPointerTrigger]) -> [ScreenPointerTrigger] {
        let targets = Set(triggers.map(\.target))
        let previous = previousInside
        let current = Dictionary(uniqueKeysWithValues: targets.map {
            ($0, Self.contains(location, in: $0, screenFrame: screenFrame, threshold: threshold))
        })
        defer {
            for (target, isInside) in current {
                previousInside[target] = isInside
            }
        }
        return triggers.filter {
            shouldFire($0,
                       wasInside: previous[$0.target] ?? false,
                       isInside: current[$0.target] ?? false,
                       time: time,
                       isDragging: isDragging)
        }
    }

    private mutating func shouldFire(_ trigger: ScreenPointerTrigger,
                                     wasInside: Bool,
                                     isInside: Bool,
                                     time: Double,
                                     isDragging: Bool) -> Bool {
        guard trigger.allowDragging || !isDragging else { return false }
        let active = switch trigger.phase {
        case .enter: isInside
        case .leave: !isInside && (wasInside || pendingSince[trigger] != nil || fired.contains(trigger))
        }
        guard active else {
            pendingSince[trigger] = nil
            fired.remove(trigger)
            return false
        }
        if fired.contains(trigger) { return false }
        let started = pendingSince[trigger] ?? time
        pendingSince[trigger] = started
        guard time - started >= trigger.repeatDelay else { return false }
        fired.insert(trigger)
        return true
    }

    private static func contains(_ point: CGPoint,
                                 in target: ScreenPointerTarget,
                                 screenFrame: CGRect,
                                 threshold: Double) -> Bool {
        switch target {
        case .topLeftCorner:
            point.x <= screenFrame.minX + threshold && point.y <= screenFrame.minY + threshold
        case .topRightCorner:
            point.x >= screenFrame.maxX - threshold && point.y <= screenFrame.minY + threshold
        case .bottomLeftCorner:
            point.x <= screenFrame.minX + threshold && point.y >= screenFrame.maxY - threshold
        case .bottomRightCorner:
            point.x >= screenFrame.maxX - threshold && point.y >= screenFrame.maxY - threshold
        case .leftEdge:
            point.x <= screenFrame.minX + threshold
        case .rightEdge:
            point.x >= screenFrame.maxX - threshold
        case .topEdge:
            point.y <= screenFrame.minY + threshold
        case .bottomEdge:
            point.y >= screenFrame.maxY - threshold
        }
    }
}
