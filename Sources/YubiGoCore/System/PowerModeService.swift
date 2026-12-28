import AppKit

@MainActor public final class PowerModeService {
    public static let shared = PowerModeService()

    private var profile = GestureProfile()
    private var recognizer = PowerModeRecognizer()
    private var previousMode: PowerMode?
    private var timer: Timer?
    private var observer: NSObjectProtocol?

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        previousMode = Self.currentMode()
        if observer == nil {
            observer = NotificationCenter.default.addObserver(forName: Notification.Name("NSProcessInfoPowerStateDidChangeNotification"),
                                                              object: nil,
                                                              queue: .main) { [weak self] _ in
                Task { @MainActor in self?.emitCurrentMode() }
            }
        }
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.emitCurrentMode() }
        }
    }

    public nonisolated static func event(previous: PowerMode?, current: PowerMode?) -> PowerModeEvent? {
        guard let current, previous != current else { return nil }
        return PowerModeEvent(mode: current)
    }

    public nonisolated static func mode(fromPMSetOutput output: String) -> PowerMode? {
        let pairs = output.split(separator: "\n").compactMap { line -> (String, Int)? in
            let parts = line.split { $0 == " " || $0 == "\t" }
            guard parts.count >= 2, let value = Int(parts[1]) else { return nil }
            return (String(parts[0]), value)
        }
        if let value = pairs.first(where: { $0.0 == "powermode" })?.1 {
            return mode(fromPMSetValue: value)
        }
        if let value = pairs.first(where: { $0.0 == "lowpowermode" })?.1 {
            return value == 1 ? .lowPower : .automatic
        }
        return nil
    }

    private nonisolated static func mode(fromPMSetValue value: Int) -> PowerMode? {
        switch value {
        case 0: .automatic
        case 1: .lowPower
        case 2: .highPower
        default: nil
        }
    }

    private static func currentMode() -> PowerMode? {
        guard let output = pmsetOutput() else { return nil }
        return mode(fromPMSetOutput: output)
    }

    private static func pmsetOutput() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-g"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        guard (try? process.run()) != nil else { return nil }
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)
    }

    private func emitCurrentMode() {
        let current = Self.currentMode()
        defer { previousMode = current }
        guard let event = Self.event(previous: previousMode, current: current),
              let action = EventTapService.powerModeAction(event: event,
                                                           profile: profile,
                                                           frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                           recognizer: recognizer) else { return }
        VariableTriggerService.shared.setVariable("power_mode", value: event.mode.bttValue)
        EventTapService.log("Power mode event recognized: \(event.mode.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}

private extension PowerMode {
    var bttValue: String {
        switch self {
        case .all: "all"
        case .automatic: "automatic"
        case .lowPower: "low-power"
        case .highPower: "high-power"
        }
    }
}
