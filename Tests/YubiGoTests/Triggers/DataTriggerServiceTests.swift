import Testing
@testable import YubiGoCore

@Suite struct DataTriggerServiceTests {
    @Test func mapsPasteboardChangeToClipboardEvents() {
        #expect(DataTriggerService.clipboardEvents(previousChangeCount: 1,
                                                  currentChangeCount: 2,
                                                  text: "hello") == [
                                                    DataTriggerEvent(kind: .clipboardContentsChanged, text: "hello"),
                                                    DataTriggerEvent(kind: .clipboardManagerDidAddItem, text: "hello"),
                                                  ])
        #expect(DataTriggerService.clipboardEvents(previousChangeCount: 2,
                                                  currentChangeCount: 2,
                                                  text: "hello").isEmpty)
    }

    @Test func mapsSelectionChangeToNonEmptySelectionEvent() {
        #expect(DataTriggerService.textSelectionEvent(previous: "old",
                                                     current: "new") == DataTriggerEvent(
                                                        kind: .textSelectionDidChange,
                                                        text: "new"
                                                     ))
        #expect(DataTriggerService.textSelectionEvent(previous: "same", current: "same") == nil)
        #expect(DataTriggerService.textSelectionEvent(previous: "old", current: "") == nil)
    }
}

extension DataTriggerServiceTests {
    @MainActor @Test func readsOnlyEnabledDataSources() {
        var clipboardReads = 0
        var selectionReads = 0
        let service = DataTriggerService(changeCount: { clipboardReads += 1; return 1 },
                                         selection: { selectionReads += 1; return "sample" })
        let clipboard = GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .clipboardContentsChanged,
                                    action: .appSwitcher, configuration: .init(dataTrigger: .init(kind: .clipboardContentsChanged)))
        let selection = GestureRule(appName: "Global", appBundleID: "BT.G", gesture: .textSelectionDidChange,
                                    action: .appSwitcher, configuration: .init(dataTrigger: .init(kind: .textSelectionDidChange)))
        service.start(profile: .init(rules: [clipboard]))
        service.poll()
        #expect(selectionReads == 0)
        service.start(profile: .init(rules: [selection]))
        service.poll()
        service.start(profile: .init())
        service.poll()
        #expect(clipboardReads == 2)
        #expect(selectionReads == 2)
    }
}
