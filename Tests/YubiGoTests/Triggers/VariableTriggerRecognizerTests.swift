import Testing
@testable import YubiGoCore

@Suite struct VariableTriggerRecognizerTests {
    @Test func matchesKindAndVariableName() {
        let recognizer = VariableTriggerRecognizer()
        let event = VariableTriggerEvent(kind: .variableValueChanged, name: "mode", value: "dark")

        #expect(recognizer.recognize(event, trigger: VariableTrigger(kind: .variableValueChanged, name: "mode")))
        #expect(recognizer.recognize(event, trigger: VariableTrigger(kind: .variableValueChanged, name: "*")))
        #expect(!recognizer.recognize(event, trigger: VariableTrigger(kind: .dynamicJSVariable, name: "mode")))
        #expect(!recognizer.recognize(event, trigger: VariableTrigger(kind: .variableValueChanged, name: "other")))
    }
}
