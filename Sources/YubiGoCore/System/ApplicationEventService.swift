import AppKit

@MainActor public final class ApplicationEventService {
    public static let shared = ApplicationEventService()

    private var profile = GestureProfile()
    private var observers = [NSObjectProtocol]()
    private var axObservers = [pid_t: AXObserver]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard observers.isEmpty else { return }

        let center = NSWorkspace.shared.notificationCenter
        observers = Self.workspaceNotifications.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
                let pid = app.processIdentifier
                let notificationName = note.name
                let shouldObserveAX = notificationName == NSWorkspace.didLaunchApplicationNotification ||
                    notificationName == NSWorkspace.didActivateApplicationNotification
                let events = Self.events(forWorkspaceNotification: notificationName, application: app)
                Task { @MainActor in
                    if shouldObserveAX {
                        self?.observeApplication(pid: pid)
                    }
                    for event in events {
                        self?.emit(event)
                    }
                }
            }
        }
        NSWorkspace.shared.runningApplications.forEach { observeApplication(pid: $0.processIdentifier) }
    }

    public nonisolated static func events(forWorkspaceNotification name: Notification.Name,
                                          application: NSRunningApplication) -> [ApplicationEvent] {
        let kinds: [ApplicationEventKind] = switch name {
        case NSWorkspace.didLaunchApplicationNotification: [.appDidLaunch]
        case NSWorkspace.didActivateApplicationNotification: [.appDidActivate, .appDidChange, .switchToApplication]
        case NSWorkspace.didDeactivateApplicationNotification: [.appDidDeactivate]
        case NSWorkspace.didTerminateApplicationNotification: [.appDidTerminate]
        default: []
        }
        return kinds.map {
            ApplicationEvent(kind: $0,
                             appPath: application.bundleURL?.path,
                             bundleIdentifier: application.bundleIdentifier)
        }
    }

    public nonisolated static func events(forAXNotification name: String,
                                          application: NSRunningApplication,
                                          windowTitle: String?) -> [ApplicationEvent] {
        let kinds: [ApplicationEventKind] = switch name {
        case kAXFocusedWindowChangedNotification:
            [.focusedWindowDidChange, .focusedWindowOrTitleDidChange, .switchToWindow]
        case kAXTitleChangedNotification:
            [.focusedWindowOrTitleDidChange]
        case kAXWindowCreatedNotification:
            [.specificAppDidCreateWindow]
        case kAXUIElementDestroyedNotification:
            [.specificAppDidDestroyWindow]
        default:
            []
        }
        return kinds.map {
            ApplicationEvent(kind: $0,
                             appPath: application.bundleURL?.path,
                             bundleIdentifier: application.bundleIdentifier,
                             windowIdentifier: windowTitle)
        }
    }

    private func observeApplication(pid: pid_t) {
        guard pid > 0, axObservers[pid] == nil else { return }
        var observer: AXObserver?
        guard AXObserverCreate(pid, axObserverCallback, &observer) == .success, let observer else { return }

        let app = AXUIElementCreateApplication(pid)
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for notification in Self.applicationAXNotifications {
            AXObserverAddNotification(observer, app, notification as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .commonModes)
        axObservers[pid] = observer
    }

    fileprivate func handleAXNotification(_ name: String, pid: pid_t, windowTitle: String?) {
        guard let app = NSRunningApplication(processIdentifier: pid) else { return }
        if name == kAXFocusedWindowChangedNotification,
           let focusedWindow = focusedWindow(for: pid) {
            observeWindow(focusedWindow, observer: axObservers[pid])
        }
        for event in Self.events(forAXNotification: name, application: app, windowTitle: windowTitle) {
            emit(event)
        }
    }

    private func observeWindow(_ window: AXUIElement, observer: AXObserver?) {
        guard let observer else { return }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        AXObserverAddNotification(observer, window, kAXTitleChangedNotification as CFString, refcon)
        AXObserverAddNotification(observer, window, kAXUIElementDestroyedNotification as CFString, refcon)
    }

    private func emit(_ event: ApplicationEvent) {
        guard let action = EventTapService.applicationEventAction(event: event,
                                                                  profile: profile,
                                                                  frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier) else { return }
        EventTapService.log("Application event recognized: \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private static let workspaceNotifications: [Notification.Name] = [
        NSWorkspace.didLaunchApplicationNotification,
        NSWorkspace.didActivateApplicationNotification,
        NSWorkspace.didDeactivateApplicationNotification,
        NSWorkspace.didTerminateApplicationNotification,
    ]

    private static let applicationAXNotifications = [
        kAXFocusedWindowChangedNotification,
        kAXWindowCreatedNotification,
    ]
}

private let axObserverCallback: AXObserverCallback = { _, element, notification, _ in
    var pid: pid_t = 0
    AXUIElementGetPid(element, &pid)
    let notificationName = notification as String
    let title = axTitle(element)
    Task { @MainActor in
        ApplicationEventService.shared.handleAXNotification(notificationName, pid: pid, windowTitle: title)
    }
}

private func focusedWindow(for pid: pid_t) -> AXUIElement? {
    let app = AXUIElementCreateApplication(pid)
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &value) == .success else { return nil }
    return (value as! AXUIElement)
}

private func axTitle(_ element: AXUIElement) -> String? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, kAXTitleAttribute as CFString, &value) == .success else { return nil }
    return value as? String
}
