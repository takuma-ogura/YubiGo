import Testing
@testable import YubiGoCore

@Suite struct SensorRecognizerTests {
    @Test func recognizesThresholdCrossingsAndInitialOption() {
        var recognizer = SensorRecognizer()
        let trigger = SensorTrigger(metric: "accelerometer.z",
                                    condition: .above(0.5, retriggerDelta: 0.2, triggerOnInitial: false))

        let initialAbove = recognizer.recognize(value: 0.6, metric: "accelerometer.z", trigger: trigger)
        let below = recognizer.recognize(value: 0.4, metric: "accelerometer.z", trigger: trigger)
        let crossed = recognizer.recognize(value: 0.6, metric: "accelerometer.z", trigger: trigger)
        let belowRetriggerDelta = recognizer.recognize(value: 0.7, metric: "accelerometer.z", trigger: trigger)
        let retriggered = recognizer.recognize(value: 0.9, metric: "accelerometer.z", trigger: trigger)

        #expect(!initialAbove)
        #expect(!below)
        #expect(crossed)
        #expect(!belowRetriggerDelta)
        #expect(retriggered)

        let initial = SensorTrigger(metric: "lidAngle", condition: .below(45, retriggerDelta: 5, triggerOnInitial: true))
        let initialBelow = recognizer.recognize(value: 30, metric: "lidAngle", trigger: initial)
        #expect(initialBelow)
    }

    @Test func recognizesAbruptChangeAndRepeatedImpacts() {
        var recognizer = SensorRecognizer()
        let abrupt = SensorTrigger(metric: "ambientLight", condition: .abruptChange(20))

        let first = recognizer.recognize(value: 100, metric: "ambientLight", trigger: abrupt)
        let smallChange = recognizer.recognize(value: 115, metric: "ambientLight", trigger: abrupt)
        let largeChange = recognizer.recognize(value: 140, metric: "ambientLight", trigger: abrupt)

        #expect(!first)
        #expect(!smallChange)
        #expect(largeChange)

        let knock = SensorTrigger(metric: "accelerometer.impact", condition: .impact(sensitivity: 5, count: 2))
        let weak = recognizer.recognizeImpact(score: 4, time: 0, trigger: knock)
        let firstKnock = recognizer.recognizeImpact(score: 6, time: 0.1, trigger: knock)
        let secondKnock = recognizer.recognizeImpact(score: 7, time: 0.4, trigger: knock)
        let laterSingleKnock = recognizer.recognizeImpact(score: 8, time: 1.5, trigger: knock)

        #expect(!weak)
        #expect(!firstKnock)
        #expect(secondKnock)
        #expect(!laterSingleKnock)
    }
}
