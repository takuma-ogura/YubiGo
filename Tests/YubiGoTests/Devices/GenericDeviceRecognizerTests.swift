import Testing
@testable import YubiGoCore

@Suite struct GenericDeviceRecognizerTests {
    @Test func recognizesDeviceCommandAndRequiredValues() {
        let recognizer = GenericDeviceRecognizer()
        let trigger = GenericDeviceTrigger(deviceName: "Surface Dial*",
                                           command: "rotateRight",
                                           requiredValues: ["control": "dial", "pressed": "true"])

        #expect(recognizer.recognize(.init(deviceName: "Surface Dial 2",
                                           command: "rotateRight",
                                           values: ["control": "dial", "pressed": "true"]),
                                     trigger: trigger))
        #expect(!recognizer.recognize(.init(deviceName: "Surface Dial 2",
                                            command: "rotateLeft",
                                            values: ["control": "dial", "pressed": "true"]),
                                      trigger: trigger))
        #expect(!recognizer.recognize(.init(deviceName: "Other Device",
                                            command: "rotateRight",
                                            values: ["control": "dial", "pressed": "true"]),
                                      trigger: trigger))
    }
}
