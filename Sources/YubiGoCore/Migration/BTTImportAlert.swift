import AppKit

@MainActor
func presentBTTImport(state: AppState, file: URL? = nil, onApply: () -> Void = {}) {
    let strings = AppStrings(language: state.language)
    do {
        let preview = try state.previewBTTImport(fromJSON: file.map { try Data(contentsOf: $0) })
        let summary = preview.summary
        let alert = NSAlert()
        alert.messageText = strings.previewBTT
        alert.informativeText = strings.bttPreview(summary)
        if !summary.issues.isEmpty {
            let details = NSScrollView(frame: NSRect(x: 0, y: 0, width: 440, height: 150))
            details.hasVerticalScroller = true
            let text = NSTextView(frame: details.contentView.bounds)
            text.isEditable = false
            text.isVerticallyResizable = true
            text.autoresizingMask = [.width]
            text.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
            text.string = summary.issues.map(strings.bttIssue).joined(separator: "\n\n")
            details.documentView = text
            alert.accessoryView = details
        }
        let hasConflicts = summary.conflicts > 0
        if !hasConflicts && summary.added == 0 {
            alert.addButton(withTitle: strings.ok)
            alert.runModal()
            return
        }
        alert.addButton(withTitle: hasConflicts ? strings.keepMetal : strings.importFromBTT)
        alert.addButton(withTitle: strings.cancel).keyEquivalent = "\u{1b}"
        if hasConflicts { alert.addButton(withTitle: strings.preferBTT) }
        let plan: BTTImportPlan
        switch alert.runModal() {
        case .alertFirstButtonReturn: plan = preview
        case .alertThirdButtonReturn where hasConflicts: plan = preview.preferringBTT()
        default: return
        }
        try state.applyBTTImport(plan)
        onApply()
        presentAppAlert(strings.bttReport(plan.summary), strings: strings)
    } catch AppStateError.profileSaveFailed {
        presentAppAlert(strings.saveFailed, strings: strings)
    } catch {
        presentAppAlert(strings.importFailed, strings: strings)
    }
}
