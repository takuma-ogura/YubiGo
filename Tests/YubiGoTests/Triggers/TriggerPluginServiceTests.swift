import Testing
@testable import YubiGoCore

@Suite struct TriggerPluginServiceTests {
    @Test func buildsTriggerPluginVariables() {
        let event = TriggerPluginEvent(pluginIdentifier: "com.example.watch",
                                       context: ["clipboardContent": "hello", "count": "2"])

        #expect(TriggerPluginService.variables(for: event) == [
            "TriggerPlugin_clipboardContent": "hello",
            "TriggerPlugin_count": "2",
        ])
    }
}
