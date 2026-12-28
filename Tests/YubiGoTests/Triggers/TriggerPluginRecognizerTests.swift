import Testing
@testable import YubiGoCore

struct TriggerPluginRecognizerTests {
    @Test func matchesPluginIdentifier() {
        let recognizer = TriggerPluginRecognizer()
        let event = TriggerPluginEvent(pluginIdentifier: "com.example.watch", context: [:])

        #expect(recognizer.recognize(event, trigger: TriggerPluginTrigger(pluginIdentifier: "com.example.watch")))
        #expect(recognizer.recognize(event, trigger: TriggerPluginTrigger(pluginIdentifier: nil)))
        #expect(!recognizer.recognize(event, trigger: TriggerPluginTrigger(pluginIdentifier: "com.example.other")))
    }
}
