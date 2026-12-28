import AppKit
import IOKit.ps

@MainActor public final class BatteryService {
    public static let shared = BatteryService()

    private var profile = GestureProfile()
    private var recognizer = BatteryRecognizer()
    private var source: CFRunLoopSource?

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        emitCurrentState()
        guard source == nil, let source = IOPSNotificationCreateRunLoopSource(batteryPowerSourceChanged, nil)?.takeRetainedValue() else {
            return
        }
        self.source = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
    }

    public nonisolated static func state(powerSourceType: String,
                                         currentCapacity: Int,
                                         maxCapacity: Int) -> BatteryState? {
        guard maxCapacity > 0 else { return nil }
        let percent = Double(currentCapacity) / Double(maxCapacity) * 100
        return BatteryState(percent: percent, isACPowered: powerSourceType == kIOPSACPowerValue)
    }

    public nonisolated static func currentState() -> BatteryState? {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sourceType = IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String?,
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return nil }
        for source in list {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any],
                  let current = description[kIOPSCurrentCapacityKey] as? Int,
                  let max = description[kIOPSMaxCapacityKey] as? Int,
                  let state = state(powerSourceType: sourceType, currentCapacity: current, maxCapacity: max) else { continue }
            return state
        }
        return nil
    }

    fileprivate func emitCurrentState() {
        guard let state = Self.currentState(),
              let action = EventTapService.batteryAction(state: state,
                                                         profile: profile,
                                                         frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                         recognizer: &recognizer) else { return }
        EventTapService.log("Battery trigger recognized: \(Int(state.percent.rounded()))% -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}

private func batteryPowerSourceChanged(_ context: UnsafeMutableRawPointer?) {
    Task { @MainActor in
        BatteryService.shared.emitCurrentState()
    }
}
