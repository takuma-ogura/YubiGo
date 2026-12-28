import Testing
@testable import YubiGoCore

@Suite struct InputTextTriggerServiceTests {
    @Test func buildsBTTInputTextVariables() {
        let event = InputTextTriggerEvent(text: "deploy staging")

        #expect(InputTextTriggerService.variables(for: event) == [
            "BTTInputText": "deploy staging",
            "BTTInputTextReceived": "deploy staging",
        ])
    }
}
