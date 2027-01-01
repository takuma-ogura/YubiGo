import AppKit
import QuartzCore

/// 指の光の動き。途中で次の操作が来ても、いまの明るさと位置からつなぐ
struct GlowMotion {
    struct Light {
        var position = CGPoint.zero
        /// 少し前の位置へ向かう尾
        var tail = CGVector.zero
        var press = 0.0
        var alpha = 0.0
        /// 波紋の進み（0〜1）
        var ripple = 0.0
        var rests = false
        fileprivate var velocity = 0.0
        /// 直前の表示位置とのずれ
        fileprivate var drift = CGVector.zero
    }

    static let maximumLights = 5
    private static let hold = 0.40
    private static let tapPress = 0.19
    private static let movePress = 0.33
    private static let secondTap = 0.23

    private(set) var lights = [Light](repeating: Light(), count: maximumLights)
    private(set) var padAlpha = 0.0
    private var fingers: [GlowFinger] = []
    private var hasPad = false
    private var doubled = false
    private var reduceMotion = false
    private var time = 0.0

    var isVisible: Bool { lights.contains { $0.alpha > 0.004 } }

    mutating func start(_ layout: GlowLayout, doubled: Bool, reduceMotion: Bool, shift: CGVector) {
        fingers = layout.fingers
        hasPad = layout.pad != nil
        self.doubled = doubled
        self.reduceMotion = reduceMotion
        time = 0
        for (index, finger) in fingers.enumerated() {
            let start = position(of: finger, at: 0)
            if lights[index].alpha < 0.06 {
                lights[index] = Light()
            } else {
                lights[index].drift = CGVector(dx: lights[index].position.x + shift.dx - start.x,
                                               dy: lights[index].position.y + shift.dy - start.y)
            }
            lights[index].rests = finger.rests
        }
        dim()
        for index in fingers.count..<Self.maximumLights {
            lights[index].position.x += shift.dx
            lights[index].position.y += shift.dy
        }
    }

    mutating func step(_ dt: Double) {
        if doubled, time < Self.secondTap, time + dt >= Self.secondTap { dim() }
        time += dt
        let end = Self.hold + (doubled ? Self.secondTap : 0)
        // 2回目のタップは、1回目と同じ動きをもう一度
        let beat = doubled && time >= Self.secondTap ? time - Self.secondTap : time
        for index in lights.indices {
            let finger = index < fingers.count ? fingers[index] : nil
            let lit = finger != nil && time < end
            let moves = (finger?.path.count ?? 0) > 1
            lights[index].alpha += ((lit ? 1 : 0) - lights[index].alpha) * (1 - exp(-dt / (lit ? 0.022 : 0.12)))
            if let finger {
                let now = position(of: finger, at: time), before = position(of: finger, at: time - 0.062)
                lights[index].drift.dx *= exp(-dt / 0.028)
                lights[index].drift.dy *= exp(-dt / 0.028)
                lights[index].position = CGPoint(x: now.x + lights[index].drift.dx, y: now.y + lights[index].drift.dy)
                lights[index].tail = CGVector(dx: before.x - now.x, dy: before.y - now.y)
                lights[index].ripple = moves || finger.rests || reduceMotion ? 0 : min(max((beat - 0.035) / 0.37, 0), 1)
            }
            let pressed = lit && (finger?.rests == true || reduceMotion || beat < (moves ? Self.movePress : Self.tapPress))
            press(&lights[index], toward: pressed ? 1 : 0, dt: dt)
        }
        padAlpha += ((hasPad && time < end ? 1 : 0) - padAlpha) * (1 - exp(-dt / 0.045))
    }

    /// いったん暗くして、続けて叩いた回数を見分けられるようにする
    private mutating func dim() {
        for index in lights.indices {
            lights[index].press = 0
            lights[index].velocity = 0
        }
    }

    /// 行き過ぎずに止まるばね
    private func press(_ light: inout Light, toward goal: Double, dt: Double) {
        guard !reduceMotion else {
            light.press = goal
            light.velocity = 0
            return
        }
        let frequency = 3.4 * 2 * Double.pi, steps = max(1, Int((dt / 0.004).rounded(.up)))
        for _ in 0..<steps {
            let h = dt / Double(steps)
            light.velocity += (frequency * frequency * (goal - light.press) - 2 * frequency * light.velocity) * h
            light.press += light.velocity * h
        }
    }

    private func position(of finger: GlowFinger, at time: Double) -> CGPoint {
        let progress = reduceMotion ? 1 : 1 - pow(1 - min(max((time - 0.04) / 0.29, 0), 1), 3)
        let place = progress * Double(finger.path.count - 1), index = min(Int(place), max(finger.path.count - 2, 0))
        let from = finger.path[index], to = finger.path[min(index + 1, finger.path.count - 1)], part = place - Double(index)
        return CGPoint(x: from.x + (to.x - from.x) * part, y: from.y + (to.y - from.y) * part)
    }
}

/// 六角に並ぶ微細な穴ごとに、下から漏れる光の量を求めて描く
final class FingerGlowView: NSView {
    private static let pitch = CGSize(width: 3.2, height: 3.2 * 0.866)
    private static let restColor = SIMD3(0.47, 0.54, 0.56)

    private var motion = GlowMotion()
    private var pad: CGSize?
    private var color = FingerGlowColor.orange
    private(set) var link: CADisplayLink?
    private var lastTick: CFTimeInterval?
    /// 光が消えきったときに呼ぶ
    var onFinish: (() -> Void)?

    func play(_ layout: GlowLayout, color: FingerGlowColor, doubled: Bool, reduceMotion: Bool, shift: CGVector) {
        self.color = color
        pad = layout.pad ?? pad
        motion.start(layout, doubled: doubled, reduceMotion: reduceMotion, shift: shift)
        guard link == nil else { return }
        lastTick = nil
        link = displayLink(target: self, selector: #selector(tick(_:)))
        link?.add(to: .main, forMode: .common)
    }

    @objc private func tick(_ link: CADisplayLink) {
        let dt = min(link.timestamp - (lastTick ?? link.timestamp - link.duration), 0.048)
        lastTick = link.timestamp
        advance(by: dt)
    }

    func advance(by dt: Double) {
        motion.step(dt)
        needsDisplay = true
        guard !motion.isVisible else { return }
        stop()
        onFinish?()
    }

    func stop() {
        link?.invalidate()
        link = nil
        window?.orderOut(nil)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard motion.isVisible, let context = NSGraphicsContext.current?.cgContext else { return }
        context.translateBy(x: bounds.midX, y: bounds.midY)
        let lights = motion.lights.filter { $0.alpha > 0.004 }
        let tint = color.rgb, core = tint + (SIMD3(repeating: 1) - tint) * 0.36, rim = tint * 0.34
        for light in lights where !light.rests { drawHaze(light, tint, in: context) }

        let rows = Int(bounds.height / 2 / Self.pitch.height), columns = Int(bounds.width / 2 / Self.pitch.width)
        for row in -rows...rows {
            let shift = row.isMultiple(of: 2) ? 0 : Self.pitch.width / 2
            for column in -columns...columns {
                let hole = CGPoint(x: Double(column) * Self.pitch.width + shift, y: Double(row) * Self.pitch.height)
                var glow = 0.0, rest = padLight(at: hole)
                for light in lights {
                    if light.rests {
                        rest += light.alpha * 0.8 * exp(-pow(hole.distance(to: light.position), 2) / 52)
                    } else {
                        glow += Self.glow(of: light, at: hole)
                    }
                }
                if rest > 0.04 {
                    fill(hole, 0.42 + 0.80 * min(rest, 1), Self.restColor, Self.smoothstep(0.04, 0.4, rest), in: context)
                }
                if glow > 0.03 {
                    let radius = 0.38 + 0.98 * min(glow, 1)
                    if glow > 0.2 { fill(hole, radius + 0.34, rim, 0.34 * Self.smoothstep(0.2, 0.7, glow), in: context) }
                    fill(hole, radius, tint + (core - tint) * Self.smoothstep(0.85, 1.25, glow),
                         Self.smoothstep(0.03, 0.38, glow), in: context)
                }
            }
        }
    }

    private static func glow(of light: GlowMotion.Light, at hole: CGPoint) -> Double {
        let tail = CGVector(dx: light.tail.dx * 2.4, dy: light.tail.dy * 2.4), length = hypot(tail.dx, tail.dy)
        let offset = CGVector(dx: hole.x - light.position.x, dy: hole.y - light.position.y)
        let along = min(max((offset.dx * tail.dx + offset.dy * tail.dy) / max(length * length, 1e-4), 0), 1)
        let distance = hypot(offset.dx - tail.dx * along, offset.dy - tail.dy * along)
        let fade = 1 - 0.75 * along * smoothstep(0, 14, length)
        var glow = light.alpha * (0.5 + 0.6 * min(max(light.press, 0), 1.2)) * fade * exp(-distance * distance / 64)
        if light.ripple > 0, light.ripple < 1 {
            let edge = (hypot(offset.dx, offset.dy) - (5 + 27 * light.ripple)) / 3.6
            glow += light.alpha * 0.62 * pow(1 - light.ripple, 2) * exp(-edge * edge)
        }
        return glow
    }

    /// 感知面の枠に重なる穴だけを、置いた指と同じ色でともす
    private func padLight(at hole: CGPoint) -> Double {
        guard let pad, motion.padAlpha > 0.004 else { return 0 }
        let radius = 11.0
        let x = abs(hole.x) - pad.width / 2 + radius, y = abs(hole.y) - pad.height / 2 + radius
        let edge = hypot(max(x, 0), max(y, 0)) + min(max(x, y), 0) - radius
        return motion.padAlpha * 0.5 * exp(-edge * edge / 2.2)
    }

    private func drawHaze(_ light: GlowMotion.Light, _ tint: SIMD3<Double>, in context: CGContext) {
        let stops = stride(from: 0.0, through: 1, by: 0.125).map { $0 }
        let colors = stops.map { Self.cgColor(tint, 0.17 * light.alpha * (exp(-$0 * $0 * 6) - exp(-6))) }
        guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray,
                                        locations: stops.map { CGFloat($0) }) else { return }
        context.drawRadialGradient(gradient, startCenter: light.position, startRadius: 0,
                                   endCenter: light.position, endRadius: 30, options: [])
    }

    private func fill(_ center: CGPoint, _ radius: Double, _ rgb: SIMD3<Double>, _ alpha: Double, in context: CGContext) {
        context.setFillColor(Self.cgColor(rgb, alpha))
        context.fillEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
    }

    private static func cgColor(_ rgb: SIMD3<Double>, _ alpha: Double) -> CGColor {
        CGColor(srgbRed: rgb.x, green: rgb.y, blue: rgb.z, alpha: alpha)
    }

    private static func smoothstep(_ low: Double, _ high: Double, _ value: Double) -> Double {
        let t = min(max((value - low) / (high - low), 0), 1)
        return t * t * (3 - 2 * t)
    }
}
