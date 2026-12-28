import AppKit
import IOKit
import IOKit.pwr_mgt

@MainActor public final class SystemEventService {
    public static let shared = SystemEventService()

    private var profile = GestureProfile()
    private var workspaceObservers = [NSObjectProtocol]()
    private var notificationPort: IONotificationPortRef?
    private var rootDomain: io_service_t = 0
    private var clamshellNotifier: io_object_t = 0

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard workspaceObservers.isEmpty else { return }

        let center = NSWorkspace.shared.notificationCenter
        workspaceObservers = Self.workspaceNotifications.map { name in
            center.addObserver(forName: name, object: nil, queue: .main) { [weak self] note in
                guard let event = Self.event(forWorkspaceNotification: note.name) else { return }
                Task { @MainActor in
                    self?.emit(event)
                }
            }
        }

        observeDistributedNotifications()
        observeClamshell()
    }

    public nonisolated static func event(forWorkspaceNotification name: Notification.Name) -> SystemEvent? {
        let kind: SystemEventKind? = switch name {
        case NSWorkspace.willSleepNotification: .beforeMacGoesToSleep
        case NSWorkspace.didWakeNotification: .afterMacWakesFromSleep
        case NSWorkspace.sessionDidResignActiveNotification: .didLockScreen
        case NSWorkspace.sessionDidBecomeActiveNotification: .didUnlockScreen
        case NSWorkspace.activeSpaceDidChangeNotification: .activeSpaceDidChange
        default: nil
        }
        return kind.map(SystemEvent.init(kind:))
    }

    public nonisolated static func event(forDistributedNotificationName name: String) -> SystemEvent? {
        distributedNotificationMap[name].map(SystemEvent.init(kind:))
    }

    public nonisolated static let clamshellStateChangeMessage: UInt32 = 0xE0034100

    public nonisolated static func events(forPowerMessage type: UInt32, argument: UInt) -> [SystemEvent] {
        guard type == clamshellStateChangeMessage else { return [] }
        let isClosed = argument & UInt(kClamshellStateBit) != 0
        return [SystemEvent(kind: isClosed ? .didCloseLid : .didOpenLid)]
    }

    private func observeDistributedNotifications() {
        for name in Self.distributedNotificationMap.keys {
            DistributedNotificationCenter.default().addObserver(self,
                                                                selector: #selector(handleDistributedNotification(_:)),
                                                                name: Notification.Name(name),
                                                                object: nil,
                                                                suspensionBehavior: .deliverImmediately)
        }
    }

    private func observeClamshell() {
        guard notificationPort == nil else { return }
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }

        var notifier: io_object_t = 0
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        let status = IOServiceAddInterestNotification(port,
                                                      root,
                                                      kIOGeneralInterest,
                                                      systemEventPowerCallback,
                                                      refcon,
                                                      &notifier)
        guard status == KERN_SUCCESS else {
            IOObjectRelease(root)
            IONotificationPortDestroy(port)
            return
        }

        if let source = IONotificationPortGetRunLoopSource(port) {
            CFRunLoopAddSource(CFRunLoopGetMain(), source.takeUnretainedValue(), .commonModes)
        }
        rootDomain = root
        clamshellNotifier = notifier
        notificationPort = port
    }

    @objc private func handleDistributedNotification(_ notification: Notification) {
        guard let event = Self.event(forDistributedNotificationName: notification.name.rawValue) else { return }
        emit(event)
    }

    fileprivate func handlePowerMessage(type: UInt32, argument: UInt) {
        for event in Self.events(forPowerMessage: type, argument: argument) {
            emit(event)
        }
    }

    private func emit(_ event: SystemEvent) {
        guard let action = EventTapService.systemEventAction(event: event,
                                                             profile: profile,
                                                             frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier) else { return }
        EventTapService.log("System event recognized: \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private static let workspaceNotifications: [Notification.Name] = [
        NSWorkspace.willSleepNotification,
        NSWorkspace.didWakeNotification,
        NSWorkspace.sessionDidResignActiveNotification,
        NSWorkspace.sessionDidBecomeActiveNotification,
        NSWorkspace.activeSpaceDidChangeNotification,
    ]

    private nonisolated static let distributedNotificationMap: [String: SystemEventKind] = [
        "com.apple.screensaver.didstart": .didStartScreenSaver,
        "com.apple.screensaver.didstop": .didStopScreenSaver,
        "com.apple.screenIsLocked": .didLockScreen,
        "com.apple.screenIsUnlocked": .didUnlockScreen,
        "com.apple.Spotlight.show": .spotlightDidShow,
        "com.apple.Spotlight.hide": .spotlightDidHide,
    ]
}

private let systemEventPowerCallback: IOServiceInterestCallback = { refcon, _, messageType, messageArgument in
    guard let refcon else { return }
    let service = Unmanaged<SystemEventService>.fromOpaque(refcon).takeUnretainedValue()
    let argument = UInt(bitPattern: messageArgument)
    Task { @MainActor in
        service.handlePowerMessage(type: messageType, argument: argument)
    }
}
