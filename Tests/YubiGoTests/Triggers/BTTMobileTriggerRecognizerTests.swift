import Testing
@testable import YubiGoCore

struct BTTMobileTriggerRecognizerTests {
    @Test func matchesConnectionStateAndDeviceName() {
        let recognizer = BTTMobileTriggerRecognizer()
        let trigger = BTTMobileTrigger(kind: .connected, deviceName: "iPad")

        #expect(recognizer.recognize(BTTMobileTriggerEvent(kind: .connected, deviceName: "iPad"),
                                     trigger: trigger))
        #expect(!recognizer.recognize(BTTMobileTriggerEvent(kind: .disconnected, deviceName: "iPad"),
                                      trigger: trigger))
        #expect(!recognizer.recognize(BTTMobileTriggerEvent(kind: .connected, deviceName: "iPhone"),
                                      trigger: trigger))
    }

    @Test func emptyDeviceNameMatchesAnyMobileClient() {
        let recognizer = BTTMobileTriggerRecognizer()
        let event = BTTMobileTriggerEvent(kind: .disconnected, deviceName: "iPhone")

        #expect(recognizer.recognize(event, trigger: BTTMobileTrigger(kind: .disconnected, deviceName: nil)))
        #expect(recognizer.recognize(event, trigger: BTTMobileTrigger(kind: .disconnected, deviceName: "*")))
    }
}
