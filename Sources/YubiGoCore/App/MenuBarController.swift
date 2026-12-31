import Cocoa
import SwiftUI

extension Notification.Name {
    static let metalPopoverDidClose = Notification.Name("MetalPopoverDidClose")
    static let metalPopoverTabSwipe = Notification.Name("MetalPopoverTabSwipe")
}

enum PopoverTab: Int {
    case gestures, speed, settings

    func neighbor(_ direction: TabSwipe.Direction) -> Self? {
        Self(rawValue: rawValue + direction.rawValue)
    }
}

struct TabSwipe {
    enum Direction: Int { case previous = -1, next = 1 }
    private var travel: CGPoint?

    mutating func update(_ phase: NSEvent.Phase, x: CGFloat, y: CGFloat,
                         momentum: NSEvent.Phase = []) -> Direction? {
        if phase == .began { travel = .zero }
        guard momentum.isEmpty, phase == .began || phase == .changed, var delta = travel else {
            travel = nil
            return nil
        }
        delta.x += x
        delta.y += y
        let horizontal = abs(delta.x), vertical = abs(delta.y)
        // Once the list starts scrolling, keep that gesture vertical until fingers lift.
        if vertical >= 8 && horizontal < vertical * 1.5 {
            travel = nil
            return nil
        }
        guard horizontal >= 32 else {
            travel = delta
            return nil
        }
        travel = nil
        return delta.x < 0 ? .next : .previous
    }
}

@MainActor
public final class MenuBarController: NSObject, NSPopoverDelegate {
    private let statusItem: NSStatusItem
    private let popover: NSPopover
    private var popoverAnchor: NSPanel?
    private let state: AppState
    private var strings: AppStrings { AppStrings(language: state.language) }
    private var eventMonitor: Any?
    private var scrollMonitor: Any?
    private var savedPopoverBehavior: NSPopover.Behavior?
    private var bespokeWillShowObserver: NSObjectProtocol?
    private var bespokeDidCloseObserver: NSObjectProtocol?

    public init(state: AppState, onSync: @escaping () -> Void) {
        self.state = state
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        popover = NSPopover()
        super.init()
        popover.delegate = self
        popover.contentSize = NSSize(width: 520, height: 260)
        popover.behavior = .transient
        let content = NSHostingController(
            rootView: PopoverView(state: state, onSync: onSync, runPanel: { [weak popover] panel in
                guard let popover else { return .cancel }
                return Self.withOpenPanel(in: popover) {
                    NSApp.activate()
                    panel.level = .popUpMenu
                    return panel.runModal()
                }
            }, onResize: { [weak popover] size in
                guard let popover else { return }
                // 標準のサイズ変更は一段で飛ぶため、1コマずつ届く大きさをそのまま反映する。
                let animates = popover.animates
                popover.animates = false
                popover.contentSize = size
                popover.animates = animates
            })
        )
        content.sizingOptions = []
        popover.contentViewController = content

        if let button = statusItem.button {
            button.image = AppResources.menuBarIcon
            button.action = #selector(handleClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }

        bespokeWillShowObserver = NotificationCenter.default.addObserver(
            forName: .bespokePopupWillShow, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.savedPopoverBehavior == nil {
                    self.savedPopoverBehavior = self.popover.behavior
                }
                self.popover.behavior = .applicationDefined
            }
        }
        bespokeDidCloseObserver = NotificationCenter.default.addObserver(
            forName: .bespokePopupDidClose, object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, let saved = self.savedPopoverBehavior else { return }
                self.popover.behavior = saved
                self.savedPopoverBehavior = nil
            }
        }
        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(activeSpaceDidChange(_:)),
            name: NSWorkspace.activeSpaceDidChangeNotification, object: nil
        )
    }

    @objc private func activeSpaceDidChange(_ notification: Notification) {
        if popover.isShown && popover.behavior == .transient { popover.close() }
    }

    static func withOpenPanel(in popover: NSPopover, run: () -> NSApplication.ModalResponse) -> NSApplication.ModalResponse {
        let previous = popover.behavior
        popover.behavior = .applicationDefined
        defer { popover.behavior = previous }
        return run()
    }

    @objc private func handleClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else { return }
        if event.type == .rightMouseUp {
            showMenu()
        } else {
            togglePopover(sender)
        }
    }

    static func makePopoverAnchor(buttonFrame: NSRect, screenFrame: NSRect) -> NSPanel {
        // A status item's own window can belong to a different Space from its visible button.
        let frame = NSRect(
            x: min(max(buttonFrame.midX - 1, screenFrame.minX), screenFrame.maxX - 2),
            y: min(max(buttonFrame.minY - 1, screenFrame.minY), screenFrame.maxY - 1),
            width: 2, height: 1
        )
        let panel = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        configurePopoverWindow(panel)
        return panel
    }

    func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(nil)
            return
        }
        guard let window = sender.window, let screen = window.screen ?? NSScreen.main else { return }
        let buttonFrame = window.convertToScreen(sender.convert(sender.bounds, to: nil))
        let panel = Self.makePopoverAnchor(buttonFrame: buttonFrame, screenFrame: screen.frame)
        guard let anchor = panel.contentView else { return }
        popoverAnchor = panel
        panel.orderFrontRegardless()
        popover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .minY)
        if !popover.isShown { removePopoverAnchor() }
    }

    private func removePopoverAnchor() {
        popoverAnchor?.orderOut(nil)
        popoverAnchor = nil
        statusItem.button?.highlight(false)
    }

    public func popoverWillShow(_ notification: Notification) {
        guard let window = popover.contentViewController?.view.window else { return }
        Self.configurePopoverWindow(window)
    }

    static func configurePopoverWindow(_ window: NSWindow) {
        // The menu bar can be clicked in another app's full-screen Space while we are inactive.
        window.collectionBehavior = window.collectionBehavior
            .subtracting([.moveToActiveSpace, .primary, .auxiliary, .fullScreenPrimary, .fullScreenNone])
            .union([.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary])
        if window.level.rawValue < NSWindow.Level.statusBar.rawValue {
            window.level = .statusBar
        }
    }

    private func showMenu() {
        let menu = NSMenu()

        let aboutItem = NSMenuItem(title: strings.about, action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        menu.addItem(aboutItem)

        menu.addItem(.separator())

        let dockItem = NSMenuItem(
            title: strings.showInDock,
            action: #selector(toggleDockVisibility(_:)),
            keyEquivalent: ""
        )
        dockItem.target = self
        dockItem.state = state.showInDock ? .on : .off
        menu.addItem(dockItem)

        let importItem = NSMenuItem(
            title: strings.reimportBTT,
            action: #selector(importBTTGestures),
            keyEquivalent: ""
        )
        importItem.target = self
        menu.addItem(importItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(title: strings.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quitItem)

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(nil)
    }

    @objc private func toggleDockVisibility(_ sender: NSMenuItem) {
        state.showInDock.toggle()
    }

    @objc private func importBTTGestures() {
        presentBTTImport(state: state)
    }

    public func popoverDidShow(_ notification: Notification) {
        statusItem.button?.highlight(true)
        popover.contentViewController?.view.window?.orderFrontRegardless()
        guard eventMonitor == nil else { return }
        var swipe = TabSwipe()
        scrollMonitor = NSEvent.addLocalMonitorForEvents(matching: .scrollWheel) { [weak self] event in
            guard let self, let window = self.popover.contentViewController?.view.window,
                  event.window === window, self.savedPopoverBehavior == nil,
                  event.hasPreciseScrollingDeltas else { return event }
            if let direction = swipe.update(event.phase, x: event.scrollingDeltaX,
                                            y: event.scrollingDeltaY, momentum: event.momentumPhase) {
                NotificationCenter.default.post(name: .metalPopoverTabSwipe, object: direction)
                return nil
            }
            return event
        }
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard self?.popover.behavior == .transient else { return }
            self?.popover.performClose(nil)
        }
    }

    public func popoverDidClose(_ notification: Notification) {
        removePopoverAnchor()
        if let scrollMonitor {
            NSEvent.removeMonitor(scrollMonitor)
            self.scrollMonitor = nil
        }
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        NotificationCenter.default.post(name: .metalPopoverDidClose, object: nil)
    }
}
