import Testing
@testable import YubiGoCore

struct ScriptConditionTriggerServiceTests {
    @Test func evaluatesJXAOutput() {
        let value = ScriptConditionTriggerService.value(for: ScriptConditionTrigger(
            kind: .scriptOutputChanged,
            script: "1 + 1",
            checkInterval: 1,
            triggerForInitialValue: false
        ))

        #expect(value == "2")
    }

    @Test func usesReadableAdvancedConditionValue() {
        let value = ScriptConditionTriggerService.value(for: ScriptConditionTrigger(
            kind: .advancedTriggerConditionChanged,
            conditionData: "archived",
            conditionDescription: "Frontmost app is Safari",
            checkInterval: 1,
            triggerForInitialValue: false
        ))

        #expect(value == "Frontmost app is Safari")
    }

    @Test func evaluatesReadableAdvancedConditionAgainstVariables() {
        let trigger = ScriptConditionTrigger(
            kind: .advancedTriggerConditionChanged,
            conditionData: "archived",
            conditionDescription: "BTTActiveAppBundleIdentifier is com.apple.Safari",
            checkInterval: 1,
            triggerForInitialValue: false
        )

        let matching = ScriptConditionTriggerService.value(
            for: trigger,
            variables: ["BTTActiveAppBundleIdentifier": "com.apple.Safari"]
        )
        let mismatch = ScriptConditionTriggerService.value(
            for: trigger,
            variables: ["BTTActiveAppBundleIdentifier": "com.google.Chrome"]
        )

        #expect(matching == "true")
        #expect(mismatch == "false")
    }
}
