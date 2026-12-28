import AppKit
import Carbon.HIToolbox

@MainActor public final class InputSourceService: NSObject {
    public static let shared = InputSourceService()

    private var profile = GestureProfile()
    private var recognizer = InputSourceRecognizer()
    private var isObserving = false

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard !isObserving else { return }
        isObserving = true
        DistributedNotificationCenter.default().addObserver(
            self,
            selector: #selector(handle(_:)),
            name: Self.changedNotificationName,
            object: nil,
            suspensionBehavior: .deliverImmediately
        )
    }

    public nonisolated static func event(name: String?, identifier: String?) -> InputSourceEvent {
        InputSourceEvent(name: name, identifier: identifier)
    }

    public nonisolated static func currentEvent() -> InputSourceEvent {
        guard let source = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else {
            return event(name: nil, identifier: nil)
        }
        return event(name: stringProperty(source, kTISPropertyLocalizedName),
                     identifier: stringProperty(source, kTISPropertyInputSourceID))
    }

    private nonisolated static var changedNotificationName: Notification.Name {
        Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String)
    }

    private nonisolated static func stringProperty(_ source: TISInputSource, _ key: CFString) -> String? {
        guard let pointer = TISGetInputSourceProperty(source, key) else { return nil }
        return Unmanaged<CFString>.fromOpaque(pointer).takeUnretainedValue() as String
    }

    @objc private func handle(_ notification: Notification) {
        let event = Self.currentEvent()
        guard let action = EventTapService.inputSourceAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Input source changed: \(event.name ?? event.identifier ?? "?") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
