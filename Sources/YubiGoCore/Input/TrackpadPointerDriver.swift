import Cocoa

/// トラックパッド上の指1本の位置（mm、y は上向き）
public struct TrackpadTouch: Equatable, Sendable {
    public var id: Int
    public var x: Double
    public var y: Double

    public init(id: Int, x: Double, y: Double) {
        self.id = id
        self.x = x
        self.y = y
    }
}

/// トラックパッドの指の座標から直接カーソルを動かす。
///
/// macOS 26 の pointer イベントの delta は整数丸めと加速で1イベントごとに向き・大きさが揺れ
/// (実測で向き中央値 10°、大きさ ±24%)、倍率をかけるとガタつく。指の座標は小数精度で
/// 8ms ごとに届くため、これを mm に換算して `pixelsPerMillimeter × 倍率` でカーソルを動かす。
public struct TrackpadPointerDriver: Sendable {
    /// macOS の速度設定 3 で、通常の操作速度域のカーソル移動量を実測した値（px/mm）
    static let pixelsPerMillimeter: Double = 30
    /// 1フレームでこれを超える指の移動は、指の入れ替わりなどによる飛びとみなして無視する
    static let maxFingerStep: Double = 15

    /// 複数指では押し込みの微振動で追跡を切り替えない。単位は mm。
    private static let dragIntentDistance = 0.2
    private var dragOrigins = [Int: CGPoint]()
    private var trackedID: Int?
    private var lastPositions = [Int: CGPoint]()
    private var target: CGPoint?
    private var lastWarp: CGPoint?

    public init() {}

    /// 1フレーム分の指の座標からワープ先を返す。動かす必要がなければ nil
    /// - Parameters:
    ///   - pointerActive: macOS がトラックパッドでポインタを動かしている最中か
    ///   - buttonPressed: クリック中か（クリックしながらのドラッグでは指が2本以上になる）
    ///   - cursor: 現在のカーソル位置（ポインタ移動の開始時の基準）
    public mutating func warpPoint(touches: [TrackpadTouch], pointerActive: Bool, buttonPressed: Bool,
                                   factor: Double, cursor: CGPoint, displays: [CGRect]) -> CGPoint? {
        let positions = Dictionary(touches.map { ($0.id, CGPoint(x: $0.x, y: $0.y)) },
                                   uniquingKeysWith: { first, _ in first })
        defer { lastPositions = positions }
        // 指が入れ替わったフレームでは古い座標に引き戻さない。
        guard pointerActive, touches.count == 1 || (buttonPressed && !touches.isEmpty),
              positions.keys == lastPositions.keys, positions.count == touches.count else {
            dragOrigins = positions
            trackedID = nil
            target = nil
            lastWarp = nil
            return nil
        }

        // 複数指では基準点から最も離れた指を選ぶ。判別できるまでは macOS に任せる。
        var longest = Self.dragIntentDistance
        var move: (id: Int, dx: Double, dy: Double)?
        for touch in touches {
            guard let last = lastPositions[touch.id] else { continue }
            let dx = touch.x - last.x, dy = touch.y - last.y
            guard abs(dx) <= Self.maxFingerStep, abs(dy) <= Self.maxFingerStep else {
                dragOrigins[touch.id] = positions[touch.id]
                continue
            }
            if touches.count == 1 || (move == nil && touch.id == trackedID) {
                move = (touch.id, dx, dy)
            }
            guard touches.count > 1, let origin = dragOrigins[touch.id] else { continue }
            let distance = hypot(touch.x - origin.x, touch.y - origin.y)
            if distance > longest {
                longest = distance
                move = (touch.id, dx, dy)
            }
        }
        if longest > Self.dragIntentDistance { dragOrigins = positions }
        guard let move, move.dx != 0 || move.dy != 0 else { return nil }
        if move.id != trackedID {
            trackedID = move.id
            target = nil
            lastWarp = nil
        }
        let base = target ?? cursor
        let scale = Self.pixelsPerMillimeter * factor
        let next = Self.clamp(from: base,
                              to: CGPoint(x: base.x + move.dx * scale, y: base.y - move.dy * scale),
                              displays: displays)
        target = next
        // 小数点以下は target に持ち越し、ワープは整数座標で行う
        let warp = CGPoint(x: next.x.rounded(), y: next.y.rounded())
        guard warp != lastWarp else { return nil }
        lastWarp = warp
        return warp
    }

    /// 移動先がどのディスプレイにも入らなければ、移動元のディスプレイの端で止める
    static func clamp(from origin: CGPoint, to point: CGPoint, displays: [CGRect]) -> CGPoint {
        if displays.contains(where: { $0.contains(point) }) { return point }
        guard let display = displays.first(where: { $0.contains(origin) }) else { return origin }
        return CGPoint(x: min(max(point.x, display.minX), display.maxX - 1),
                       y: min(max(point.y, display.minY), display.maxY - 1))
    }
}

/// タップが最後にトラックパッドのポインタ移動イベントを見た時刻（systemUptime）
nonisolated(unsafe) var lastTrackpadPointerEventTime: TimeInterval = 0
/// マルチタッチのコールバックスレッドだけから触る
private nonisolated(unsafe) var trackpadPointerDriver = TrackpadPointerDriver()

enum TrackpadPointerService {
    /// 最後のポインタ移動イベントからこの時間内なら、macOS がポインタを動かしている最中とみなす
    static let activeWindow: TimeInterval = 0.05

    static func noteTrackpadPointerEvent() {
        lastTrackpadPointerEventTime = ProcessInfo.processInfo.systemUptime
    }

    /// マルチタッチのコールバックスレッドから、1フレームごとに呼ばれる
    static func handle(touches: [TrackpadTouch]) {
        let extra = currentCursorExtra
        let active = extra > 0.001
            && ProcessInfo.processInfo.systemUptime - lastTrackpadPointerEventTime < activeWindow
        guard active, let cursor = CGEvent(source: nil)?.location else {
            _ = trackpadPointerDriver.warpPoint(touches: touches, pointerActive: false, buttonPressed: false,
                                                factor: 1, cursor: .zero, displays: [])
            return
        }
        let buttonPressed = [CGMouseButton.left, .right, .center].contains {
            CGEventSource.buttonState(.combinedSessionState, button: $0)
        }
        if let warp = trackpadPointerDriver.warpPoint(touches: touches, pointerActive: true,
                                                      buttonPressed: buttonPressed, factor: 1 + extra,
                                                      cursor: cursor, displays: activeDisplayBounds()) {
            CGWarpMouseCursorPosition(warp)
        }
    }
}
