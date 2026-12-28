import AppKit

@MainActor public final class DisplayService {
    public static let shared = DisplayService()

    private var profile = GestureProfile()
    private var recognizer = DisplayRecognizer()
    private var observer: NSObjectProtocol?
    private var previousSnapshot: DisplaySnapshot?

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        previousSnapshot = Self.currentSnapshot()
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                                          object: NSApplication.shared,
                                                          queue: .main) { [weak self] _ in
            Task { @MainActor in
                self?.emitCurrentChanges()
            }
        }
    }

    public nonisolated static func events(previous: DisplaySnapshot, current: DisplaySnapshot) -> [DisplayEvent] {
        DisplayRecognizer.events(previous: previous, current: current)
    }

    public static func currentSnapshot(screens: [NSScreen] = NSScreen.screens) -> DisplaySnapshot {
        DisplaySnapshot(displays: screens.map {
            DisplayInfo(id: $0.deviceDescription[.init("NSScreenNumber")] as? UInt32 ?? 0,
                        name: $0.localizedName)
        })
    }

    private func emitCurrentChanges() {
        let current = Self.currentSnapshot()
        defer { previousSnapshot = current }
        guard let previousSnapshot else { return }
        for event in Self.events(previous: previousSnapshot, current: current) {
            emit(event)
        }
    }

    private func emit(_ event: DisplayEvent) {
        guard let action = EventTapService.displayAction(event: event,
                                                         profile: profile,
                                                         frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                         recognizer: recognizer) else { return }
        EventTapService.log("Display event recognized: \(event.kind.rawValue) \(event.display.name) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
