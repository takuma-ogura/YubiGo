import AppKit
@preconcurrency import GameController

@MainActor public final class SiriRemoteService {
    public static let shared = SiriRemoteService()

    private var recognizer = SiriRemoteRecognizer()
    private var observers = [NSObjectProtocol]()
    private var buttonGenerations = [SiriRemoteButton: Int]()
    private var lastTouch = (x: 0.5, y: 0.5)

    private init() {}

    public func start(profile: GestureProfile) {
        MultitouchGestureService.updateProfile(profile)
        guard observers.isEmpty else { return }

        if #available(macOS 11.3, *) {
            GCController.shouldMonitorBackgroundEvents = true
        }

        observers = [
            NotificationCenter.default.addObserver(forName: .GCControllerDidConnect,
                                                   object: nil,
                                                   queue: .main) { [weak self] note in
                guard let controller = note.object as? GCController else { return }
                Task { @MainActor in self?.configure(controller) }
            },
            NotificationCenter.default.addObserver(forName: .GCControllerDidDisconnect,
                                                   object: nil,
                                                   queue: .main) { _ in
                EventTapService.log("Siri Remote disconnected")
            },
        ]

        GCController.controllers().forEach(configure)
        GCController.startWirelessControllerDiscovery(completionHandler: nil)
    }

    private func configure(_ controller: GCController) {
        guard let gamepad = controller.microGamepad else { return }
        gamepad.reportsAbsoluteDpadValues = true
        gamepad.allowsRotation = false

        gamepad.buttonA.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleTouchpadClick(isPressed: pressed) }
        }
        gamepad.buttonX.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleButton(.playPause, isPressed: pressed) }
        }
        if #available(macOS 10.15, *) {
            gamepad.buttonMenu.pressedChangedHandler = { [weak self] _, _, pressed in
                Task { @MainActor in self?.handleButton(.menu, isPressed: pressed) }
            }
        }
        configureDirectionalRing(controller)
        gamepad.dpad.valueChangedHandler = { [weak self] _, x, y in
            Task { @MainActor in self?.handleTouch(x: Double(x), y: Double(y)) }
        }

        EventTapService.log("Siri Remote/GameController micro gamepad configured")
    }

    private func configureDirectionalRing(_ controller: GCController) {
        guard #available(macOS 11.3, *),
              let ring = controller.physicalInputProfile.dpads[GCInputDirectionalCardinalDpad] else { return }
        ring.left.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleButton(.buttonLeft, isPressed: pressed) }
        }
        ring.right.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleButton(.buttonRight, isPressed: pressed) }
        }
        ring.up.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleButton(.buttonUp, isPressed: pressed) }
        }
        ring.down.pressedChangedHandler = { [weak self] _, _, pressed in
            Task { @MainActor in self?.handleButton(.buttonDown, isPressed: pressed) }
        }
    }

    private func handleButton(_ button: SiriRemoteButton, isPressed: Bool) {
        let time = ProcessInfo.processInfo.systemUptime
        emit(recognizer.button(button, isPressed: isPressed, time: time))
        buttonGenerations[button, default: 0] += 1
        guard isPressed else { return }
        let generation = buttonGenerations[button] ?? 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) { [weak self] in
            guard let self, self.buttonGenerations[button] == generation else { return }
            self.emit(self.recognizer.hold(button, time: ProcessInfo.processInfo.systemUptime))
        }
    }

    private func handleTouchpadClick(isPressed: Bool) {
        let time = ProcessInfo.processInfo.systemUptime
        let gesture = recognizer.touchpadClick(x: lastTouch.x,
                                               y: lastTouch.y,
                                               isPressed: isPressed,
                                               time: time)
        emit(gesture)
        buttonGenerations[.touchpadClick, default: 0] += 1
        guard isPressed else { return }
        let generation = buttonGenerations[.touchpadClick] ?? 0
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.50) { [weak self] in
            guard let self, self.buttonGenerations[.touchpadClick] == generation else { return }
            self.emit(self.recognizer.touchpadClickHold(time: ProcessInfo.processInfo.systemUptime))
        }
    }

    private func handleTouch(x rawX: Double, y rawY: Double) {
        let touching = max(abs(rawX), abs(rawY)) > 0.05
        let x = (rawX + 1.0) / 2.0
        let y = (1.0 - rawY) / 2.0
        if touching { lastTouch = (x, y) }
        emit(recognizer.touch(x: x,
                              y: y,
                              isTouching: touching,
                              time: ProcessInfo.processInfo.systemUptime))
    }

    private func emit(_ gesture: GestureKind?) {
        guard let gesture else { return }
        if !EventTapService.executeConfiguredGesture(gesture) {
            EventTapService.log("Siri Remote gesture recognized: \(gesture.displayName), no matching rule")
        }
    }
}
