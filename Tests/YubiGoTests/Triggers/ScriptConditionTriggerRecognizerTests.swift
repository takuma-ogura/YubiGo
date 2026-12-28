import Testing
@testable import YubiGoCore

struct ScriptConditionTriggerRecognizerTests {
    @Test func triggersInitialValueOnlyWhenConfigured() {
        var recognizer = ScriptConditionTriggerRecognizer()
        let initial = ScriptConditionTrigger(kind: .scriptOutputChanged,
                                             script: "1",
                                             checkInterval: 2,
                                             triggerForInitialValue: true)
        let quiet = ScriptConditionTrigger(kind: .advancedTriggerConditionChanged,
                                           conditionData: "data",
                                           conditionDescription: "front app is Safari",
                                           checkInterval: 2,
                                           triggerForInitialValue: false)

        let initialResult = recognizer.recognize(value: "first", trigger: initial)
        let unchangedResult = recognizer.recognize(value: "first", trigger: initial)
        let quietResult = recognizer.recognize(value: "first", trigger: quiet)

        #expect(initialResult)
        #expect(!unchangedResult)
        #expect(!quietResult)
    }

    @Test func triggersWhenOutputChanges() {
        var recognizer = ScriptConditionTriggerRecognizer()
        let trigger = ScriptConditionTrigger(kind: .scriptOutputChanged,
                                             script: "Date.now()",
                                             checkInterval: 1,
                                             triggerForInitialValue: false)

        let initialResult = recognizer.recognize(value: "1", trigger: trigger)
        let unchangedResult = recognizer.recognize(value: "1", trigger: trigger)
        let changedResult = recognizer.recognize(value: "2", trigger: trigger)

        #expect(!initialResult)
        #expect(!unchangedResult)
        #expect(changedResult)
    }

    @Test func recognizesAdvancedConditionFalseToTrueTransition() {
        var recognizer = ScriptConditionTriggerRecognizer()
        let trigger = ScriptConditionTrigger(kind: .advancedTriggerConditionChanged,
                                             conditionDescription: "BTTActiveAppBundleIdentifier is com.apple.Safari",
                                             checkInterval: 1,
                                             triggerForInitialValue: false)

        let initial = recognizer.recognize(value: "false", trigger: trigger)
        let unchanged = recognizer.recognize(value: "false", trigger: trigger)
        let changed = recognizer.recognize(value: "true", trigger: trigger)

        #expect(!initial)
        #expect(!unchanged)
        #expect(changed)
    }
}
