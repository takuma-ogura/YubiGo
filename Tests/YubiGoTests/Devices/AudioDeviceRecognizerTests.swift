import Testing
@testable import YubiGoCore

@Suite struct AudioDeviceRecognizerTests {
    @Test func recognizesOutputAndInputDeviceChanges() {
        let recognizer = AudioDeviceRecognizer()
        let output = AudioDeviceTrigger(kind: .outputChanged)
        let input = AudioDeviceTrigger(kind: .inputChanged)

        #expect(recognizer.recognize(AudioDeviceEvent(kind: .outputChanged,
                                                     previousDeviceID: 1,
                                                     currentDeviceID: 2),
                                     trigger: output))
        #expect(recognizer.recognize(AudioDeviceEvent(kind: .inputChanged,
                                                     previousDeviceID: 3,
                                                     currentDeviceID: 4),
                                     trigger: output) == false)
        #expect(recognizer.recognize(AudioDeviceEvent(kind: .inputChanged,
                                                     previousDeviceID: 3,
                                                     currentDeviceID: 4),
                                     trigger: input))
    }
}
