import Testing
@testable import YubiGoCore

@Suite struct BatteryRecognizerTests {
    @Test func recognizesThresholdCrossings() {
        var recognizer = BatteryRecognizer()
        let below = BatteryTrigger(kind: .below, threshold: 20)
        let above = BatteryTrigger(kind: .above, threshold: 80)

        let initialBelow = recognizer.recognize(BatteryState(percent: 18, isACPowered: false), trigger: below)
        let resetBelow = recognizer.recognize(BatteryState(percent: 25, isACPowered: false), trigger: below)
        let crossedBelow = recognizer.recognize(BatteryState(percent: 19, isACPowered: false), trigger: below)
        let initialAbove = recognizer.recognize(BatteryState(percent: 85, isACPowered: true), trigger: above)
        let resetAbove = recognizer.recognize(BatteryState(percent: 70, isACPowered: true), trigger: above)
        let crossedAbove = recognizer.recognize(BatteryState(percent: 81, isACPowered: true), trigger: above)

        #expect(!initialBelow)
        #expect(!resetBelow)
        #expect(crossedBelow)
        #expect(!initialAbove)
        #expect(!resetAbove)
        #expect(crossedAbove)
    }

    @Test func recognizesPowerSourceTransitions() {
        var recognizer = BatteryRecognizer()
        let ac = BatteryTrigger(kind: .connectedToAC)
        let battery = BatteryTrigger(kind: .runningOnBattery)

        let initialAC = recognizer.recognize(BatteryState(percent: 50, isACPowered: true), trigger: ac)
        let switchedToBattery = recognizer.recognize(BatteryState(percent: 49, isACPowered: false), trigger: battery)
        let stillOnBattery = recognizer.recognize(BatteryState(percent: 48, isACPowered: false), trigger: battery)
        let switchedToAC = recognizer.recognize(BatteryState(percent: 48, isACPowered: true), trigger: ac)

        #expect(!initialAC)
        #expect(switchedToBattery)
        #expect(!stillOnBattery)
        #expect(switchedToAC)
    }
}
