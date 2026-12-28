import Testing
@testable import YubiGoCore

@Suite struct DataTriggerRecognizerTests {
    @Test func matchesDataTriggerKinds() {
        let recognizer = DataTriggerRecognizer()

        #expect(recognizer.recognize(DataTriggerEvent(kind: .clipboardContentsChanged, text: "hello"),
                                     trigger: DataTrigger(kind: .clipboardContentsChanged)))
        #expect(recognizer.recognize(DataTriggerEvent(kind: .clipboardManagerDidAddItem, text: "hello"),
                                     trigger: DataTrigger(kind: .clipboardManagerDidAddItem)))
        #expect(recognizer.recognize(DataTriggerEvent(kind: .textSelectionDidChange, text: "hello"),
                                     trigger: DataTrigger(kind: .textSelectionDidChange)))
        #expect(!recognizer.recognize(DataTriggerEvent(kind: .clipboardContentsChanged, text: "hello"),
                                      trigger: DataTrigger(kind: .textSelectionDidChange)))
    }
}
