import Testing
@testable import YubiGoCore

struct ConditionalActivationTriggerRecognizerTests {
    @Test func matchesActivationStateAndGroupName() {
        let recognizer = ConditionalActivationTriggerRecognizer()
        let trigger = ConditionalActivationTrigger(kind: .activated, name: "Work")

        #expect(recognizer.recognize(ConditionalActivationTriggerEvent(kind: .activated, name: "Work"),
                                     trigger: trigger))
        #expect(!recognizer.recognize(ConditionalActivationTriggerEvent(kind: .deactivated, name: "Work"),
                                      trigger: trigger))
        #expect(!recognizer.recognize(ConditionalActivationTriggerEvent(kind: .activated, name: "Home"),
                                      trigger: trigger))
    }

    @Test func emptyGroupNameMatchesAnyGroup() {
        let recognizer = ConditionalActivationTriggerRecognizer()
        let event = ConditionalActivationTriggerEvent(kind: .deactivated, name: "Focus")

        #expect(recognizer.recognize(event, trigger: ConditionalActivationTrigger(kind: .deactivated, name: nil)))
        #expect(recognizer.recognize(event, trigger: ConditionalActivationTrigger(kind: .deactivated, name: "*")))
    }
}
