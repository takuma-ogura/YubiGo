import Testing
@testable import YubiGoCore

@Suite struct NamedTriggerServiceTests {
    @Test func buildsNamedTriggerVariables() {
        let event = NamedTriggerEvent(kind: .launcherSimpleJSONItem,
                                      name: "Quick Links",
                                      payload: ["selection": "docs"])

        #expect(NamedTriggerService.variables(for: event) == [
            "BTTNamedTriggerKind": "launcherSimpleJSONItem",
            "BTTNamedTriggerName": "Quick Links",
            "BTTNamedTrigger_selection": "docs",
        ])
    }
}
