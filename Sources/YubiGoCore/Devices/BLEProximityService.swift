import AppKit
import CoreBluetooth

@MainActor public final class BLEProximityService: NSObject, @preconcurrency CBCentralManagerDelegate {
    public static let shared = BLEProximityService()

    private var profile = GestureProfile()
    private var recognizer = BLEProximityRecognizer()
    private var manager: CBCentralManager?
    private var timer: Timer?

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard manager == nil else { return }
        manager = CBCentralManager(delegate: self, queue: nil)
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.emitOutOfRangeEvents() }
        }
    }

    public nonisolated static func sample(identifier: String?,
                                          name: String?,
                                          rssi: Int,
                                          time: TimeInterval) -> BLEProximitySample {
        BLEProximitySample(device: BLEProximityDevice(identifier: identifier, name: name),
                           rssi: rssi,
                           time: time)
    }

    public func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else { return }
        central.scanForPeripherals(withServices: nil,
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    public func centralManager(_ central: CBCentralManager,
                               didDiscover peripheral: CBPeripheral,
                               advertisementData: [String: Any],
                               rssi RSSI: NSNumber) {
        let name = peripheral.name ?? advertisementData[CBAdvertisementDataLocalNameKey] as? String
        emit(recognizer.events(for: Self.sample(identifier: peripheral.identifier.uuidString,
                                                name: name,
                                                rssi: RSSI.intValue,
                                                time: Date().timeIntervalSince1970),
                               triggers: triggers))
    }

    private var triggers: [BLEProximityTrigger] {
        profile.rules.compactMap { $0.configuration?.bleProximityTrigger }
    }

    private func emitOutOfRangeEvents() {
        emit(recognizer.outOfRangeEvents(now: Date().timeIntervalSince1970, triggers: triggers))
    }

    private func emit(_ events: [BLEProximityEvent]) {
        for event in events {
            guard let action = EventTapService.bleProximityAction(
                event: event,
                profile: profile,
                frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                recognizer: recognizer
            ) else { continue }
            EventTapService.log("BLE proximity event recognized: \(event.kind.rawValue) \(event.device.name ?? event.device.identifier ?? "unknown") -> \(action.displayName)")
            GestureActionExecutor.execute(action)
        }
    }
}
