import Cocoa
import YubiGoCore
import Observation

@main
enum YubiGoEntry {
    @MainActor static func main() {
        AgentTransport.runClientIfNeeded()
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSTouchBarProvider {
    private var state: AppState!
    private var menuBarController: MenuBarController!
    private var agentServer: DispatchSourceRead?

    private let conflictingApps = [
        "cursor-speed", "LinearMouse", "CursorSense",
        "SmoothMouse", "SteerMouse", "BetterTouchTool",
    ]

    var touchBar: NSTouchBar? {
        TouchBarGestureService.shared.touchBar
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        EventTapService.log("applicationDidFinishLaunching")
        state = AppState()
        EventTapService.log("App bundle=\(Bundle.main.bundleIdentifier ?? "nil") loadedRules=\(state.gestureProfile.rules.count)")
        state.importBTTGesturesIfNeeded()
        updateMainMenu()
        state.applyDockVisibility(state.showInDock)

        if let icon = AppResources.appIcon {
            NSApp.applicationIconImage = icon
        }

        menuBarController = MenuBarController(state: state) { [weak self] in
            guard let self, let state = self.state else { return }
            EventTapService.syncFromState(state)
        }

        let commands = AgentCommands(state: state)
        agentServer = AgentTransport.startIfEnabled(commands.handle)
        startEventTapWhenReady()

        DispatchQueue.main.async { [self] in
            self.checkConflictingProcesses()
        }
    }

    private func updateMainMenu() {
        NSApp.mainMenu = withObservationTracking {
            ApplicationMenu.make(language: state.language)
        } onChange: { [weak self] in
            Task { @MainActor in self?.updateMainMenu() }
        }
    }

    private func startEventTapWhenReady() {
        let options = [
            "AXTrustedCheckOptionPrompt" as CFString: true as CFBoolean,
        ] as CFDictionary

        let trusted = AXIsProcessTrustedWithOptions(options)
        EventTapService.log("AXIsProcessTrusted=\(trusted)")

        if trusted {
            startRuntimeServices()
            return
        }

        EventTapService.log("Waiting for accessibility permission...")
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] timer in
            let ok = AXIsProcessTrusted()
            EventTapService.log("polling: trusted=\(ok)")
            if ok {
                timer.invalidate()
                Task { @MainActor in
                    guard let self else { return }
                    self.startRuntimeServices()
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
    }

    private func startRuntimeServices() {
        let profile = state.gestureProfile

        EventTapService.start(state: state)
        MultitouchGestureService.shared.start(profile: profile)

        state.onGestureProfileChange = { [weak self] previous in
            self?.updateIntegrations(previous: previous)
        }
        updateIntegrations(previous: nil)
    }

    private func updateIntegrations(previous: GestureProfile?) {
        let profile = state.gestureProfile
        // A service that lost its last enabled rule must also drop its previous profile.
        func changed(_ predicate: (GestureConfiguration) -> Bool) -> Bool {
            guard let previous else { return profile.hasRule(configuredBy: predicate) }
            func matches(_ rule: GestureRule) -> Bool {
                rule.isEnabled && rule.configuration.map(predicate) == true
            }
            return previous.rules.filter(matches) != profile.rules.filter(matches)
        }

        if profile.hasTouchBarGestureRules { TouchBarGestureService.shared.start(profile: profile) }
        if profile.hasSiriRemoteGestureRules { SiriRemoteService.shared.start(profile: profile) }
        if changed({ $0.applicationEventTrigger != nil }) { ApplicationEventService.shared.start(profile: profile) }
        if changed({ $0.systemEventTrigger != nil }) { SystemEventService.shared.start(profile: profile) }
        if changed({ $0.displayTrigger != nil }) { DisplayService.shared.start(profile: profile) }
        if changed({ $0.usbDeviceTrigger != nil }) { USBDeviceService.shared.start(profile: profile) }
        if changed({ $0.bluetoothDeviceTrigger != nil }) { BluetoothDeviceService.shared.start(profile: profile) }
        if changed({ $0.bleProximityTrigger != nil }) { BLEProximityService.shared.start(profile: profile) }
        if changed({ $0.distributedNotificationTrigger != nil }) { DistributedNotificationService.shared.start(profile: profile) }
        if changed({ $0.fileChangeTrigger != nil }) { FileChangeService.shared.start(profile: profile) }
        if changed({ $0.inputSourceTrigger != nil }) { InputSourceService.shared.start(profile: profile) }
        if changed({ $0.didOpenURLTrigger != nil }) { DidOpenURLService.shared.start(profile: profile) }
        if changed({ $0.dataTrigger != nil }) { DataTriggerService.shared.start(profile: profile) }
        if changed({ $0.variableTrigger != nil }) { VariableTriggerService.shared.start(profile: profile) }
        if changed({ $0.audioDeviceTrigger != nil }) { AudioDeviceService.shared.start(profile: profile) }
        if changed({ $0.powerModeTrigger != nil }) { PowerModeService.shared.start(profile: profile) }
        if changed({ $0.notificationTrigger != nil }) { NotificationTriggerService.shared.start(profile: profile) }
        if changed({ $0.scriptConditionTrigger != nil }) { ScriptConditionTriggerService.shared.start(profile: profile) }
        if changed({ $0.dateTimeTrigger != nil }) { DateTimeTriggerService.shared.start(profile: profile) }
        if previous == nil, changed({ $0.machineTrigger != nil }) { MachineTriggerService.shared.start(profile: profile) }
        if changed({ $0.conditionalActivationTrigger != nil }) { ConditionalActivationTriggerService.shared.start(profile: profile) }
        if changed({ $0.bttMobileTrigger != nil }) { BTTMobileTriggerService.shared.start(profile: profile) }
        if changed({ $0.dockIconTrigger != nil }) { DockIconTriggerService.shared.start(profile: profile) }
        if changed({ $0.finderContextMenuTrigger != nil }) { FinderContextMenuTriggerService.shared.start(profile: profile) }
        if changed({ $0.inputTextTrigger != nil }) { InputTextTriggerService.shared.start(profile: profile) }
        if changed({ $0.logitechCraftCrownTrigger != nil }) { LogitechCraftCrownService.shared.start(profile: profile) }
        if changed({ $0.triggerPlugin != nil }) { TriggerPluginService.shared.start(profile: profile) }
        if changed({ $0.aiTrigger != nil }) { AITriggerService.shared.start(profile: profile) }
        if changed({ $0.namedTrigger != nil }) { NamedTriggerService.shared.start(profile: profile) }
        if changed({ $0.menuBarIconTrigger != nil }) { MenuBarIconTriggerService.shared.start(profile: profile) }
        if changed({ $0.surfaceItemTrigger != nil }) { SurfaceItemTriggerService.shared.start(profile: profile) }
        if changed({ $0.streamDeckTrigger != nil }) { StreamDeckService.shared.start(profile: profile) }
        if changed({ $0.midiTrigger != nil }) { MIDIService.shared.start(profile: profile) }
        if changed({ $0.genericDeviceTrigger != nil }) { GenericDeviceService.shared.start(profile: profile) }
        if changed({ $0.batteryTrigger != nil }) { BatteryService.shared.start(profile: profile) }
        if changed({ $0.wifiTrigger != nil }) { WiFiService.shared.start(profile: profile) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        DockIconTriggerService.shared.handleReopen()
        return false
    }

    private func checkConflictingProcesses() {
        let running = NSWorkspace.shared.runningApplications
        let conflicts = running.compactMap { app -> String? in
            guard let name = app.localizedName ?? app.bundleIdentifier else { return nil }
            return conflictingApps.contains(where: { name.contains($0) }) ? name : nil
        }

        guard !conflicts.isEmpty else { return }

        let strings = AppStrings()
        let alert = NSAlert()
        alert.messageText = strings.conflictTitle
        alert.informativeText = strings.conflictMessage(conflicts)
        alert.alertStyle = .warning
        alert.addButton(withTitle: "OK")
        alert.runModal()
    }
}

private extension GestureProfile {
    func hasRule(configuredBy predicate: (GestureConfiguration) -> Bool) -> Bool {
        rules.contains { rule in
            guard rule.isEnabled, let configuration = rule.configuration else { return false }
            return predicate(configuration)
        }
    }

    var hasTouchBarGestureRules: Bool {
        hasEnabledGesture { $0.rawValue.hasPrefix("touchBar") }
    }

    var hasSiriRemoteGestureRules: Bool {
        hasEnabledGesture { $0.rawValue.hasPrefix("siriRemote") }
    }

    private func hasEnabledGesture(_ predicate: (GestureKind) -> Bool) -> Bool {
        rules.contains { $0.isEnabled && predicate($0.gesture) }
    }
}
