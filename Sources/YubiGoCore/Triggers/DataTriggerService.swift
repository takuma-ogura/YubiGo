import AppKit
import ApplicationServices

@MainActor public final class DataTriggerService {
    public static let shared = DataTriggerService()

    private var profile = GestureProfile()
    private var recognizer = DataTriggerRecognizer()
    private var timer: Timer?
    private var lastPasteboardChangeCount: Int?
    private var tracksSelection = false
    private var lastSelectedText: String?

    private let changeCount: () -> Int
    private let selection: () -> String?

    init(changeCount: @escaping () -> Int = { NSPasteboard.general.changeCount },
         selection: @escaping () -> String? = DataTriggerService.currentSelectedText) {
        self.changeCount = changeCount
        self.selection = selection
    }

    public func start(profile: GestureProfile) {
        self.profile = profile
        let kinds = Set(profile.rules.compactMap { $0.isEnabled ? $0.configuration?.dataTrigger?.kind : nil })
        if kinds.contains(.clipboardContentsChanged) || kinds.contains(.clipboardManagerDidAddItem) {
            lastPasteboardChangeCount = lastPasteboardChangeCount ?? changeCount()
        } else {
            lastPasteboardChangeCount = nil
        }
        let needsSelection = kinds.contains(.textSelectionDidChange)
        if needsSelection != tracksSelection {
            tracksSelection = needsSelection
            lastSelectedText = needsSelection ? selection() : nil
        }
        guard !kinds.isEmpty else {
            timer?.invalidate()
            timer = nil
            return
        }
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.poll() }
        }
    }

    public nonisolated static func clipboardEvents(previousChangeCount: Int,
                                                   currentChangeCount: Int,
                                                   text: String?) -> [DataTriggerEvent] {
        guard currentChangeCount != previousChangeCount else { return [] }
        return [
            DataTriggerEvent(kind: .clipboardContentsChanged, text: text),
            DataTriggerEvent(kind: .clipboardManagerDidAddItem, text: text),
        ]
    }

    public nonisolated static func textSelectionEvent(previous: String?, current: String?) -> DataTriggerEvent? {
        guard let current, !current.isEmpty, current != previous else { return nil }
        return DataTriggerEvent(kind: .textSelectionDidChange, text: current)
    }

    public nonisolated static func currentSelectedText() -> String? {
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(AXUIElementCreateSystemWide(),
                                            kAXFocusedUIElementAttribute as CFString,
                                            &focused) == .success,
              let focused else { return nil }
        var selected: CFTypeRef?
        guard AXUIElementCopyAttributeValue(focused as! AXUIElement,
                                            kAXSelectedTextAttribute as CFString,
                                            &selected) == .success else { return nil }
        return selected as? String
    }

    func poll() {
        if let previous = lastPasteboardChangeCount {
            let current = changeCount()
            lastPasteboardChangeCount = current
            for event in Self.clipboardEvents(previousChangeCount: previous, currentChangeCount: current, text: nil) {
                emit(event)
            }
        }
        guard tracksSelection else { return }
        let selectedText = selection()
        if let event = Self.textSelectionEvent(previous: lastSelectedText, current: selectedText) {
            emit(event)
        }
        lastSelectedText = selectedText
    }

    private func emit(_ event: DataTriggerEvent) {
        guard let action = EventTapService.dataTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Data trigger recognized: \(event.kind.rawValue) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
