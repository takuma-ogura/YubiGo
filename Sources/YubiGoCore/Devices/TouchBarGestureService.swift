import AppKit

struct TouchBarTouchSample: Equatable, Sendable {
    var id: Int
    var x: Double
    var y: Double

    init(id: Int, x: Double, y: Double) {
        self.id = id
        self.x = x
        self.y = y
    }
}

struct TouchBarTouchMapper {
    static func frame(samples: [TouchBarTouchSample], time: TimeInterval) -> TouchFrame {
        TouchFrame(time: time,
                   device: .touchBar,
                   touches: samples.map {
                       TouchPoint(id: $0.id,
                                  x: min(max($0.x, 0), 1),
                                  y: min(max($0.y, 0), 1))
                   })
    }
}

@MainActor public final class TouchBarGestureService: NSObject, NSTouchBarDelegate {
    public static let shared = TouchBarGestureService()

    private let gestureItemIdentifier = NSTouchBarItem.Identifier("com.ogura.metal.touchBar.gestureSurface")
    private var recognizer = GestureRecognizer()
    private var identityIDs: [ObjectIdentifier: Int] = [:]
    private var nextIdentityID = 1

    public private(set) var touchBar: NSTouchBar?

    private override init() {}

    public func start(profile: GestureProfile) {
        MultitouchGestureService.updateProfile(profile)
        recognizer = GestureRecognizer(configuration: profile.recognitionConfiguration)
        guard touchBar == nil else { return }

        let bar = NSTouchBar()
        bar.delegate = self
        bar.defaultItemIdentifiers = [gestureItemIdentifier, .otherItemsProxy]
        bar.customizationIdentifier = NSTouchBar.CustomizationIdentifier("com.ogura.metal.touchBar")
        touchBar = bar
    }

    public func touchBar(_ touchBar: NSTouchBar,
                         makeItemForIdentifier identifier: NSTouchBarItem.Identifier) -> NSTouchBarItem? {
        guard identifier == gestureItemIdentifier else { return nil }
        let item = NSCustomTouchBarItem(identifier: identifier)
        item.customizationLabel = "YubiGo! Gestures"
        item.view = TouchBarGestureView(service: self)
        return item
    }

    fileprivate func handle(touches: Set<NSTouch>, time: TimeInterval) {
        let touching = touches.filter { $0.phase != .ended && $0.phase != .cancelled }
        let samples = touching.map {
            TouchBarTouchSample(id: id(for: $0.identity),
                                x: Double($0.normalizedPosition.x),
                                y: Double($0.normalizedPosition.y))
        }
        handle(frame: TouchBarTouchMapper.frame(samples: samples, time: time))
    }

    private func handle(frame: TouchFrame) {
        guard let gesture = recognizer.update(frame) else { return }
        if !EventTapService.executeConfiguredGesture(gesture, device: frame.device) {
            EventTapService.log("Touch Bar gesture recognized: \(gesture.displayName), no matching rule")
        }
    }

    private func id(for identity: any NSObjectProtocol & NSCopying) -> Int {
        let key = ObjectIdentifier(identity as AnyObject)
        if let id = identityIDs[key] { return id }
        let id = nextIdentityID
        nextIdentityID += 1
        identityIDs[key] = id
        return id
    }
}

private final class TouchBarGestureView: NSView {
    private weak var service: TouchBarGestureService?

    init(service: TouchBarGestureService) {
        self.service = service
        super.init(frame: NSRect(x: 0, y: 0, width: 685, height: 30))
        allowedTouchTypes = .direct
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func touchesBegan(with event: NSEvent) {
        forward(event)
    }

    override func touchesMoved(with event: NSEvent) {
        forward(event)
    }

    override func touchesEnded(with event: NSEvent) {
        forward(event)
    }

    override func touchesCancelled(with event: NSEvent) {
        forward(event)
    }

    private func forward(_ event: NSEvent) {
        service?.handle(touches: event.touches(matching: .any, in: self),
                        time: ProcessInfo.processInfo.systemUptime)
    }
}
