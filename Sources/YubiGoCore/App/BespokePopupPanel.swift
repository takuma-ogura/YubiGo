import AppKit
import SwiftUI

public extension Notification.Name {
    static let bespokePopupWillShow = Notification.Name("Metal.BespokePopupWillShow")
    static let bespokePopupDidClose = Notification.Name("Metal.BespokePopupDidClose")
}

@MainActor
final class BespokePopupPanel: NSPanel {
    private var localMonitor: Any?
    private var globalMonitor: Any?
    private var parentClosedObserver: NSObjectProtocol?

    init<Content: View>(rootView: Content, contentSize: NSSize) {
        super.init(
            contentRect: NSRect(origin: .zero, size: contentSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isFloatingPanel = true
        level = .popUpMenu
        becomesKeyOnlyIfNeeded = true
        hidesOnDeactivate = false
        isReleasedWhenClosed = false

        let hosting = NSHostingView(rootView: rootView)
        hosting.frame = NSRect(origin: .zero, size: contentSize)
        hosting.autoresizingMask = [.width, .height]
        contentView = hosting
    }

    enum HorizontalAlignment {
        case leading
        case trailing
    }

    func show(below anchor: NSView, gap: CGFloat, horizontalAlignment: HorizontalAlignment = .leading) {
        guard let anchorWindow = anchor.window else { return }
        let viewRect = anchor.convert(anchor.bounds, to: nil)
        let screenRect = anchorWindow.convertToScreen(viewRect)
        let originX: CGFloat
        switch horizontalAlignment {
        case .leading:
            originX = screenRect.minX
        case .trailing:
            originX = screenRect.maxX - frame.width
        }
        let origin = NSPoint(
            x: originX,
            y: screenRect.minY - frame.height - gap
        )
        setFrameOrigin(origin)

        anchorWindow.addChildWindow(self, ordered: .above)
        orderFrontRegardless()

        NotificationCenter.default.post(name: .bespokePopupWillShow, object: nil)

        startMonitors()
        observeParentClose(anchorWindow: anchorWindow)
    }

    func dismiss() {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        localMonitor = nil
        globalMonitor = nil
        if let observer = parentClosedObserver {
            NotificationCenter.default.removeObserver(observer)
            parentClosedObserver = nil
        }
        parent?.removeChildWindow(self)
        orderOut(nil)
        NotificationCenter.default.post(name: .bespokePopupDidClose, object: nil)
    }

    private func startMonitors() {
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] event in
            guard let self else { return event }
            if event.window === self {
                return event
            }
            self.dismiss()
            return nil
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            self?.dismiss()
        }
    }

    private func observeParentClose(anchorWindow: NSWindow) {
        parentClosedObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.willCloseNotification,
            object: anchorWindow,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.dismiss()
            }
        }
    }
}
