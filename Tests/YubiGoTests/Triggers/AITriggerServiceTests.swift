import Testing
@testable import YubiGoCore

@Suite struct AITriggerServiceTests {
    @Test func buildsAITriggerVariables() {
        let event = AITriggerEvent(kind: .customAgent, name: "Writer", prompt: "summarize")

        #expect(AITriggerService.variables(for: event) == [
            "BTTAITriggerKind": "customAgent",
            "BTTAITriggerName": "Writer",
            "BTTAITriggerPrompt": "summarize",
        ])
    }
}
