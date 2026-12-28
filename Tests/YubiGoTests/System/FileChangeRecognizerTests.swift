import Testing
@testable import YubiGoCore

@Suite struct FileChangeRecognizerTests {
    @Test func matchesKindAndWatchedPath() {
        let recognizer = FileChangeRecognizer()
        let event = FileChangeEvent(kind: .fileModified, path: "/Users/me/Documents/report.txt")

        #expect(recognizer.recognize(event, trigger: FileChangeTrigger(paths: ["/Users/me/Documents"], kind: .fileModified)))
        #expect(recognizer.recognize(event, trigger: FileChangeTrigger(paths: ["/Users/me/Documents"], kind: .all)))
        #expect(!recognizer.recognize(event, trigger: FileChangeTrigger(paths: ["/Users/me/Desktop"], kind: .fileModified)))
        #expect(!recognizer.recognize(event, trigger: FileChangeTrigger(paths: ["/Users/me/Documents"], kind: .fileRemoved)))
    }
}
