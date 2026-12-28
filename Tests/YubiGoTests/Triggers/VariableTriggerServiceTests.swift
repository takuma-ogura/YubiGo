import Testing
@testable import YubiGoCore

@Suite struct VariableTriggerServiceTests {
    @Test func emitsVariableChangeEventsOnlyWhenValueChanges() {
        #expect(VariableTriggerService.events(name: "mode",
                                             oldValue: "light",
                                             newValue: "dark") == [
                                                VariableTriggerEvent(kind: .variableValueChanged,
                                                                     name: "mode",
                                                                     value: "dark"),
                                             ])
        #expect(VariableTriggerService.events(name: "mode", oldValue: "dark", newValue: "dark").isEmpty)
    }

    @Test func emitsDynamicVariableEventForDynamicPrefix() {
        #expect(VariableTriggerService.events(name: "dynamic_now",
                                             oldValue: nil,
                                             newValue: "12:00") == [
                                                VariableTriggerEvent(kind: .variableValueChanged,
                                                                     name: "dynamic_now",
                                                                     value: "12:00"),
                                                VariableTriggerEvent(kind: .dynamicJSVariable,
                                                                     name: "dynamic_now",
                                                                     value: "12:00"),
                                             ])
    }
}
