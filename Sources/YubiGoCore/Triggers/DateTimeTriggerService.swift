import AppKit

@MainActor public final class DateTimeTriggerService {
    public static let shared = DateTimeTriggerService()

    private var profile = GestureProfile()
    private var recognizer = DateTimeTriggerRecognizer()
    private var timer: Timer?

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard !profile.rules.contains(where: { $0.configuration?.dateTimeTrigger != nil }) else {
            startTimer()
            return
        }
        timer?.invalidate()
        timer = nil
    }

    private func startTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.emit(Date()) }
        }
    }

    private func emit(_ date: Date) {
        guard let action = EventTapService.dateTimeTriggerAction(
            event: DateTimeTriggerEvent(date: date),
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: &recognizer
        ) else { return }
        EventTapService.log("Date/time trigger recognized -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
