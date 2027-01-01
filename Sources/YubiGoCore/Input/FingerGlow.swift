import AppKit

/// ジェスチャー表示の色。叩いた指と動かした指に使う
public enum FingerGlowColor: String, CaseIterable, Codable, Sendable {
    case orange, yellow, green, blue, purple, pink

    var rgb: SIMD3<Double> {
        switch self {
        case .orange: [0.941, 0.365, 0.196]
        case .yellow: [0.960, 0.690, 0.090]
        case .green: [0.150, 0.690, 0.400]
        case .blue: [0.130, 0.480, 0.960]
        case .purple: [0.540, 0.340, 0.940]
        case .pink: [0.930, 0.270, 0.540]
        }
    }
}

/// ジェスチャーに使った指1本。y は上向き
struct GlowFinger: Equatable {
    /// 動かなかった指は1点だけ持つ
    var path: [CGPoint]
    /// TipTap や TipSwipe で置いたままの指
    var rests = false
}

private extension GestureKind {
    /// TipTap の指の本数と、叩く指が左から何番目か
    var tipTap: (count: Int, tapped: Int)? {
        switch self {
        case .tipTapLeft: (2, 0)
        case .tipTapRight: (2, 1)
        case .tipTapLeftTwoFinger: (3, 0)
        case .tipTapMiddle: (3, 1)
        case .tipTapRightTwoFinger: (3, 2)
        case .tipTapLeftThreeFinger: (4, 0)
        case .tipTapRightThreeFinger: (4, 3)
        case .tipTapLeftFourFinger: (5, 0)
        case .tipTapRightFourFinger: (5, 4)
        default: nil
        }
    }

    func isNamed(_ pattern: String) -> Bool { rawValue.range(of: pattern, options: .regularExpression) != nil }
}

/// 触れている指を追い、反応した瞬間に「どの指がどう動いたか」を返す
struct FingerTracker {
    private struct Track {
        let began: TimeInterval
        var seen: TimeInterval
        var position: CGPoint
        /// 直前のフレームからの移動。次の位置の見当をつける
        var step = CGVector.zero
        var path: [CGPoint]

        func distance(to point: CGPoint) -> Double {
            CGPoint(x: position.x + step.dx, y: position.y + step.dy).distance(to: point)
        }
    }

    /// これより短い移動は、置いた指の揺れとみなす（感知面に対する比率）
    static let minimumTravel = 0.06
    private static let sampleGap = 0.02
    private static let maximumSamples = 64
    /// 1フレームでこれより離れた位置は、別の指とみなす
    private static let maximumStep = 0.15
    /// 検出が一瞬途切れても、同じ指として続ける時間
    private static let dropout: TimeInterval = 0.03

    private var tracks: [Track] = []
    private var isTouching = false

    mutating func follow(_ frame: TouchFrame) {
        // 認識器は触れる直前の指も数えるため、ここでも同じ指を数える
        var points = frame.touches.filter { !$0.isPalm }.map { CGPoint(x: $0.x, y: $0.y) }
        // 離した直後に確定するタップのため、記録は次に触れるまで残す
        if !isTouching, !points.isEmpty { tracks.removeAll() }
        isTouching = !points.isEmpty

        // 指の番号は操作の途中で別の指へ移ることがある。番号は使わず、近い位置どうしを同じ指とみなす
        var waiting = tracks.indices.filter { frame.time - tracks[$0].seen <= Self.dropout }
        while let (track, point) = nearest(waiting, points) {
            advance(track, to: points.remove(at: point), at: frame.time)
            waiting.removeAll { $0 == track }
        }
        guard !points.isEmpty else { return }
        tracks.removeAll { frame.time - $0.seen > Self.dropout }
        // 指がそろう前の動きは、このジェスチャーの動きではない
        for index in tracks.indices { tracks[index].path = [tracks[index].position] }
        tracks += points.map { Track(began: frame.time, seen: frame.time, position: $0, path: [$0]) }
    }

    func fingers(for gesture: GestureKind) -> [GlowFinger] {
        guard let complete = tracks.map(\.began).max() else { return [] }
        // タップやクリックの最中に指がずれても、軌跡は描かない
        let travels = gesture.isNamed("Swipe|Pinch|rotate|Circle|Drawing|Scroll|Dragging|Move")
        return tracks.filter { $0.seen >= complete }
            .sorted { $0.path[0].x < $1.path[0].x }
            .prefix(GlowMotion.maximumLights)
            .map { track in
                let moved = travels && track.path.travel >= Self.minimumTravel
                // TipTap は最後に触れた指が、叩いた指
                let rests = gesture.tipTap != nil ? track.began < complete : !moved && gesture.isNamed("^tipSwipe")
                return GlowFinger(path: moved ? track.path : [track.path[0]], rests: rests)
            }
    }

    private func nearest(_ indices: [Int], _ points: [CGPoint]) -> (track: Int, point: Int)? {
        indices.flatMap { track in points.indices.map { (track: track, point: $0) } }
            .map { (pair: $0, distance: tracks[$0.track].distance(to: points[$0.point])) }
            .filter { $0.distance <= Self.maximumStep }
            .min { $0.distance < $1.distance }?.pair
    }

    private mutating func advance(_ index: Int, to point: CGPoint, at time: TimeInterval) {
        let previous = tracks[index].position
        tracks[index].step = CGVector(dx: point.x - previous.x, dy: point.y - previous.y)
        tracks[index].position = point
        tracks[index].seen = time
        guard let last = tracks[index].path.last, last.distance(to: point) >= Self.sampleGap else { return }
        tracks[index].path.append(point)
        if tracks[index].path.count > Self.maximumSamples { tracks[index].path.removeFirst() }
    }
}

/// 指の座標をカーソルのすぐ上へ並べる。単位は pt、指の座標は表示面の中心が原点
struct GlowLayout: Equatable {
    static let canvas = CGSize(width: 240, height: 200)
    /// 感知面の表示サイズ。およそ 1mm を 1.1pt で見せる
    private static let trackpad = CGSize(width: 142, height: 92)
    private static let magicMouse = CGSize(width: 57, height: 98)
    /// 短い操作でも向きが読める移動量
    private static let legibleTravel = 32.0
    private static let lightRadius = 9.0
    /// TipTap は指が近いため、感知面より広げて見せる
    private static let tipTapScale = 1.4
    /// TipTap の光の間隔。実際の指の間隔をこの範囲に収める
    private static let tipTapSpacing = 28.0...64.0
    private static let tipTapWidth = 160.0
    /// これより縦に並ぶと、左右が読めない
    private static let tipTapTilt = Double.pi / 6
    private static let gapAboveCursor = 4.0
    private static let cursorHeight = 24.0

    private(set) var fingers: [GlowFinger]
    /// 触れた場所に意味がある操作で描く、感知面の枠
    private(set) var pad: CGSize?
    /// 表示面の左下（スクリーン座標）
    private(set) var origin = CGPoint.zero

    init(fingers: [GlowFinger], gesture: GestureKind, device: TouchDeviceKind, cursor: CGPoint, screen: CGRect) {
        let placed = gesture.isNamed("Upper|Side|[Cc]orner|Edge|TapTop|TapBottom")
        let surface = device == .magicMouse ? Self.magicMouse : Self.trackpad
        let scale = placed ? 0.6 : 1
        let size = CGSize(width: surface.width * scale, height: surface.height * scale)
        // 枠を描くときは、端の指の光も枠の中に収める
        let inset = placed ? Self.lightRadius * 2 : 0
        self.fingers = fingers.map { finger in
            GlowFinger(path: finger.path.map { CGPoint(x: ($0.x - 0.5) * (size.width - inset), y: ($0.y - 0.5) * (size.height - inset)) },
                       rests: finger.rests)
        }
        if let tipTap = gesture.tipTap { self.fingers = Self.row(self.fingers, count: tipTap.count, tapped: tipTap.tapped) }
        var content: CGRect
        if placed {
            pad = size
            content = CGRect(x: -size.width / 2, y: -size.height / 2, width: size.width, height: size.height)
        } else {
            stretchShortMoves()
            content = self.fingers.flatMap(\.path).bounds.insetBy(dx: -Self.lightRadius, dy: -Self.lightRadius)
            for index in self.fingers.indices {
                self.fingers[index].path = self.fingers[index].path.map {
                    CGPoint(x: $0.x - content.midX, y: $0.y - content.midY)
                }
            }
        }

        let half = content.width / 2
        let x = min(max(cursor.x, screen.minX + half), screen.maxX - half)
        var bottom = cursor.y + Self.gapAboveCursor
        if bottom + content.height > screen.maxY { bottom = cursor.y - Self.cursorHeight - content.height }
        origin = CGPoint(x: (x - Self.canvas.width / 2).rounded(),
                         y: (bottom + content.height / 2 - Self.canvas.height / 2).rounded())
    }

    /// TipTap の指を、実際の間隔と傾きで左から並べる。どれを叩いたかは認識した操作に合わせる
    private static func row(_ fingers: [GlowFinger], count: Int, tapped: Int) -> [GlowFinger] {
        var places = fingers.map(\.path[0])
        let taps = fingers.indices.filter { !fingers[$0].rests }
        if places.count == count {
            // 縦に近い並びでは、左右の順が認識と食い違うことがある
            if taps.count == 1 { places.insert(places.remove(at: taps[0]), at: tapped) }
        } else {
            places = (0..<count).map { CGPoint(x: Double($0) * 24, y: 0) }
        }
        var point = CGPoint.zero
        return places.indices.map { index in
            if index > 0 {
                let dx = abs(places[index].x - places[index - 1].x), dy = places[index].y - places[index - 1].y
                let widest = min(tipTapSpacing.upperBound, tipTapWidth / Double(count - 1))
                let spacing = min(max(hypot(dx, dy) * tipTapScale, tipTapSpacing.lowerBound), widest)
                let tilt = min(max(atan2(dy, dx), -tipTapTilt), tipTapTilt)
                point = CGPoint(x: point.x + spacing * cos(tilt), y: point.y + spacing * sin(tilt))
            }
            return GlowFinger(path: [point], rests: index != tapped)
        }
    }

    private mutating func stretchShortMoves() {
        let travel = fingers.map(\.path.travel).max() ?? 0
        guard travel > 0, travel < Self.legibleTravel else { return }
        let factor = min(Self.legibleTravel / travel, 3)
        // 指どうしが近い側を固定し、ピンチの指が行き違わないようにする
        let closing = fingers.map { $0.path.last! }.bounds.diagonal < fingers.map { $0.path[0] }.bounds.diagonal
        for index in fingers.indices {
            let path = fingers[index].path
            let anchor = closing ? path.last! : path[0]
            fingers[index].path = path.map {
                CGPoint(x: anchor.x + ($0.x - anchor.x) * factor, y: anchor.y + ($0.y - anchor.y) * factor)
            }
        }
    }
}

/// ジェスチャーが反応した瞬間に、使った指をカーソルのそばで光らせる
@MainActor public final class FingerGlow {
    public static let shared = FingerGlow()

    var isEnabled = true {
        didSet {
            guard !isEnabled else { return }
            trackers.removeAll()
            dismiss()
        }
    }
    var color = FingerGlowColor.orange
    private var trackers = [TouchDeviceKind: FingerTracker]()
    /// 光っている間だけ持つ
    private(set) var panel: NSPanel?

    init() {}

    func follow(_ frame: TouchFrame) {
        guard isEnabled else { return }
        trackers[frame.device, default: FingerTracker()].follow(frame)
    }

    func show(_ gesture: GestureKind, device: TouchDeviceKind) {
        guard isEnabled else { return }
        let cursor = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { NSMouseInRect(cursor, $0.frame, false) }) ?? NSScreen.main else { return }
        let layout = GlowLayout(fingers: trackers[device]?.fingers(for: gesture) ?? [], gesture: gesture, device: device,
                                cursor: cursor, screen: screen.frame)
        guard !layout.fingers.isEmpty else { return }
        // 光っている間は同じパネルで動きをつなぐ。いまの Space に出ていないパネルは使わない
        if let panel, !(panel.isVisible && panel.isOnActiveSpace) { dismiss() }
        let panel = self.panel ?? Self.makePanel()
        self.panel = panel
        guard let view = panel.contentView as? FingerGlowView else { return }
        view.onFinish = { [weak self, weak panel] in
            if self?.panel === panel { self?.panel = nil }
        }
        let previous = panel.frame.origin
        panel.setFrameOrigin(layout.origin)
        panel.orderFrontRegardless()
        view.play(layout, color: color, doubled: gesture.isNamed("DoubleTap"),
                  reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                  shift: CGVector(dx: previous.x - layout.origin.x, dy: previous.y - layout.origin.y))
    }

    /// 光を止めてパネルを捨てる。隠して使い回したパネルが、フルスクリーンの Space に
    /// 出ないことがあったため、次に光らせるときは作り直す
    private func dismiss() {
        (panel?.contentView as? FingerGlowView)?.stop()
        panel = nil
    }

    /// 設定画面で、選んだ色と動きを確かめるための見本
    func preview() { show(.tipTapRight, device: .trackpad) }

    static func makePanel() -> NSPanel {
        let panel = NSPanel(contentRect: NSRect(origin: .zero, size: GlowLayout.canvas),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.animationBehavior = .none
        panel.level = .screenSaver
        panel.collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.contentView = FingerGlowView(frame: NSRect(origin: .zero, size: GlowLayout.canvas))
        return panel
    }
}

private extension Array where Element == CGPoint {
    /// 始点からいちばん離れた距離
    var travel: Double { map { $0.distance(to: self[0]) }.max() ?? 0 }

    var bounds: CGRect {
        reduce(CGRect.null) { $0.union(CGRect(origin: $1, size: .zero)) }
    }
}

private extension CGRect {
    var diagonal: Double { hypot(width, height) }
}
