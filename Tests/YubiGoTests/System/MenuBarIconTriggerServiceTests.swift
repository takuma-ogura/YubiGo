import Testing
@testable import YubiGoCore

@Suite struct MenuBarIconTriggerServiceTests {
    @Test func buildsMenuBarIconVariables() {
        let event = MenuBarIconTriggerEvent(kind: .shellScript, name: "Build", payload: ["state": "ok"])

        #expect(MenuBarIconTriggerService.variables(for: event) == [
            "BTTMenuBarIconKind": "shellScript",
            "BTTMenuBarIconName": "Build",
            "BTTMenuBarIcon_state": "ok",
        ])
    }
}
