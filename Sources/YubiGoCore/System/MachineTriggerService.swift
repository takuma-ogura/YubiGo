import AppKit
import IOKit

@MainActor public final class MachineTriggerService {
    public static let shared = MachineTriggerService()

    private var didEmit = false
    private var recognizer = MachineTriggerRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        guard !didEmit, profile.rules.contains(where: { $0.configuration?.machineTrigger != nil }),
              let serial = Self.currentSerialNumber() else { return }
        didEmit = true
        guard let action = EventTapService.machineTriggerAction(
            event: MachineTriggerEvent(serialNumber: serial),
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Machine launch trigger recognized -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func currentSerialNumber() -> String? {
        let platformExpert = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPlatformExpertDevice"))
        guard platformExpert != 0 else { return nil }
        defer { IOObjectRelease(platformExpert) }
        guard let value = IORegistryEntryCreateCFProperty(platformExpert,
                                                          "IOPlatformSerialNumber" as CFString,
                                                          kCFAllocatorDefault,
                                                          0)?.takeRetainedValue() as? String else { return nil }
        return value
    }
}
