import AppKit

@MainActor public final class DidOpenURLService: NSObject {
    public static let shared = DidOpenURLService()

    private var profile = GestureProfile()
    private var recognizer = DidOpenURLRecognizer()
    private var isObserving = false

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard !isObserving else { return }
        isObserving = true
        NSAppleEventManager.shared().setEventHandler(
            self,
            andSelector: #selector(handleGetURL(event:reply:)),
            forEventClass: AEEventClass(kInternetEventClass),
            andEventID: AEEventID(kAEGetURL)
        )
    }

    public nonisolated static func urlString(from event: NSAppleEventDescriptor) -> String? {
        event.paramDescriptor(forKeyword: keyDirectObject)?.stringValue
    }

    @objc private func handleGetURL(event: NSAppleEventDescriptor, reply: NSAppleEventDescriptor) {
        guard let url = Self.urlString(from: event) else { return }
        let event = DidOpenURLEvent(url: url)
        guard let action = EventTapService.didOpenURLAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Did open URL: \(url) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
