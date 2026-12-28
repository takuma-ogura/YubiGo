import CoreGraphics
import Foundation

public struct DrawingTemplate: Equatable, Sendable {
    public var name: String
    public var points: [CGPoint]
    public var directionMatters: Bool

    public init(name: String, points: [CGPoint], directionMatters: Bool = true) {
        self.name = name
        self.points = points
        self.directionMatters = directionMatters
    }
}

public struct DrawingPoint: Codable, Hashable, Sendable {
    public var x: Double
    public var y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }

    public var cgPoint: CGPoint {
        CGPoint(x: x, y: y)
    }
}

public struct DrawingMatch: Equatable, Sendable {
    public var name: String
    public var score: Double
}

public struct DrawingRecognizer: Sendable {
    private let templates: [(name: String, points: [CGPoint], directionMatters: Bool)]
    private static let sampleCount = 32
    private static let size: CGFloat = 1

    public init(templates: [DrawingTemplate]) {
        self.templates = templates.map {
            ($0.name, Self.normalize($0.points, count: Self.sampleCount, size: Self.size), $0.directionMatters)
        }
    }

    public func recognize(_ points: [CGPoint], minimumScore: Double = 0.70) -> DrawingMatch? {
        let candidate = Self.normalize(points, count: Self.sampleCount, size: Self.size)
        guard !candidate.isEmpty else { return nil }
        let best = templates.map { template in
            let score = 1 - Self.pathDistance(candidate, template.points) / Double(Self.size)
            let reverseScore = 1 - Self.pathDistance(candidate, Array(template.points.reversed())) / Double(Self.size)
            return (template.name, template.directionMatters ? score : max(score, reverseScore))
        }.max { $0.1 < $1.1 }
        guard let best, best.1 >= minimumScore else { return nil }
        return DrawingMatch(name: best.0, score: best.1)
    }

    private static func normalize(_ points: [CGPoint], count: Int, size: CGFloat) -> [CGPoint] {
        translate(scale(resample(points, count: count), to: size))
    }

    private static func resample(_ points: [CGPoint], count: Int) -> [CGPoint] {
        guard points.count > 1 else { return points }
        let interval = pathLength(points) / CGFloat(count - 1)
        var points = points
        var result = [points[0]]
        var distance: CGFloat = 0
        var index = 1
        while index < points.count {
            let segment = points[index - 1].distance(to: points[index])
            guard segment > 0 else {
                index += 1
                continue
            }
            if distance + segment >= interval {
                let ratio = (interval - distance) / segment
                let point = CGPoint(x: points[index - 1].x + ratio * (points[index].x - points[index - 1].x),
                                    y: points[index - 1].y + ratio * (points[index].y - points[index - 1].y))
                result.append(point)
                points.insert(point, at: index)
                distance = 0
                index += 1
            } else {
                distance += segment
                index += 1
            }
        }
        while result.count < count { result.append(points.last!) }
        return result
    }

    private static func scale(_ points: [CGPoint], to size: CGFloat) -> [CGPoint] {
        guard let minX = points.map(\.x).min(), let maxX = points.map(\.x).max(),
              let minY = points.map(\.y).min(), let maxY = points.map(\.y).max() else { return [] }
        let width = max(maxX - minX, 0.0001)
        let height = max(maxY - minY, 0.0001)
        return points.map { CGPoint(x: ($0.x - minX) / width * size, y: ($0.y - minY) / height * size) }
    }

    private static func translate(_ points: [CGPoint]) -> [CGPoint] {
        guard !points.isEmpty else { return [] }
        let center = CGPoint(x: points.reduce(0) { $0 + $1.x } / CGFloat(points.count),
                             y: points.reduce(0) { $0 + $1.y } / CGFloat(points.count))
        return points.map { CGPoint(x: $0.x - center.x, y: $0.y - center.y) }
    }

    private static func pathDistance(_ lhs: [CGPoint], _ rhs: [CGPoint]) -> Double {
        Double(zip(lhs, rhs).reduce(CGFloat(0)) { $0 + $1.0.distance(to: $1.1) } / CGFloat(lhs.count))
    }

    private static func pathLength(_ points: [CGPoint]) -> CGFloat {
        zip(points, points.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }
}

private extension CGPoint {
    func distance(to other: CGPoint) -> CGFloat {
        hypot(x - other.x, y - other.y)
    }
}
