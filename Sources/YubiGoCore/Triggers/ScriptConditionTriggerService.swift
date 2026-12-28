import AppKit

@MainActor public final class ScriptConditionTriggerService {
    public static let shared = ScriptConditionTriggerService()

    private var profile = GestureProfile()
    private var recognizer = ScriptConditionTriggerRecognizer()
    private var timer: Timer?
    private var lastPoll = [ScriptConditionTrigger: Date]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard !profile.rules.contains(where: { $0.configuration?.scriptConditionTrigger != nil }) else {
            startTimer()
            return
        }
        timer?.invalidate()
        timer = nil
    }

    public nonisolated static func value(for trigger: ScriptConditionTrigger) -> String? {
        value(for: trigger, variables: [:])
    }

    public nonisolated static func value(for trigger: ScriptConditionTrigger,
                                         variables: [String: String]) -> String? {
        switch trigger.kind {
        case .scriptOutputChanged:
            guard let script = trigger.script, !script.isEmpty else { return nil }
            return runJXA(script)
        case .advancedTriggerConditionChanged:
            if let description = trigger.conditionDescription,
               let result = AdvancedConditionEvaluator(variables: variables).evaluate(description) {
                return result ? "true" : "false"
            }
            return trigger.conditionDescription ?? trigger.conditionData
        }
    }

    private static func liveVariables() -> [String: String] {
        var values = [
            "BTTActiveAppBundleIdentifier": NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "",
            "BTTActiveAppName": NSWorkspace.shared.frontmostApplication?.localizedName ?? "",
        ]
        for name in values.keys {
            if let value = VariableTriggerService.shared.stringVariable(name) {
                values[name] = value
            }
        }
        return values
    }

    private func startTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
    }

    private func poll() {
        let now = Date()
        for rule in scriptConditionRules() {
            guard let trigger = rule.configuration?.scriptConditionTrigger,
                  shouldPoll(trigger, now: now),
                  let value = Self.value(for: trigger, variables: Self.liveVariables()) else { continue }
            lastPoll[trigger] = now
            emit(ScriptConditionTriggerEvent(kind: trigger.kind, value: value))
        }
    }

    private func shouldPoll(_ trigger: ScriptConditionTrigger, now: Date) -> Bool {
        guard let previous = lastPoll[trigger] else { return true }
        return now.timeIntervalSince(previous) >= trigger.checkInterval
    }

    private func emit(_ event: ScriptConditionTriggerEvent) {
        guard let action = EventTapService.scriptConditionTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: &recognizer
        ) else { return }
        EventTapService.log("Script/condition trigger recognized: \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private func scriptConditionRules() -> [GestureRule] {
        profile.rules.filter { $0.isEnabled && $0.configuration?.scriptConditionTrigger != nil }
    }

    private nonisolated static func runJXA(_ script: String) -> String? {
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
        process.arguments = ["-l", "JavaScript", "-e", script]
        process.standardOutput = output
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            guard process.terminationStatus == 0 else { return nil }
            let data = output.fileHandleForReading.readDataToEndOfFile()
            return String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines)
        } catch {
            return nil
        }
    }
}
