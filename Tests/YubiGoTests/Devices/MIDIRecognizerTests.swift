import Testing
@testable import YubiGoCore

@Suite struct MIDIRecognizerTests {
    @Test func recognizesCommandNumberDeviceChannelAndValueCondition() {
        var recognizer = MIDIRecognizer()
        let trigger = MIDITrigger(command: 159,
                                  number: 64,
                                  deviceName: "KeyLab*",
                                  channel: 2,
                                  valueCondition: .greaterThan(63))

        let match = recognizer.recognize(.init(command: 159, number: 64, value: 80, channel: 2, deviceName: "KeyLab mk3"),
                                         trigger: trigger)
        let lowValue = recognizer.recognize(.init(command: 159, number: 64, value: 40, channel: 2, deviceName: "KeyLab mk3"),
                                            trigger: trigger)
        let wrongNumber = recognizer.recognize(.init(command: 159, number: 65, value: 80, channel: 2, deviceName: "KeyLab mk3"),
                                               trigger: trigger)

        #expect(match)
        #expect(!lowValue)
        #expect(!wrongNumber)
    }

    @Test func tracksActiveNotesAndTreatsZeroVelocityNoteOnAsNoteOff() {
        var recognizer = MIDIRecognizer()
        let trigger = MIDITrigger(command: 159, number: 67, requiredActiveNumbers: [60, 64])

        let firstNote = recognizer.recognize(.init(command: 159, number: 60, value: 127), trigger: trigger)
        let secondNote = recognizer.recognize(.init(command: 159, number: 64, value: 127), trigger: trigger)
        let chord = recognizer.recognize(.init(command: 159, number: 67, value: 127), trigger: trigger)
        let noteOff = recognizer.recognize(.init(command: 159, number: 60, value: 0), trigger: trigger)
        let missingChordNote = recognizer.recognize(.init(command: 159, number: 67, value: 127), trigger: trigger)

        #expect(!firstNote)
        #expect(!secondNote)
        #expect(chord)
        #expect(!noteOff)
        #expect(!missingChordNote)
    }

    @Test func recognizesRelativeValueChanges() {
        var recognizer = MIDIRecognizer()
        let increased = MIDITrigger(command: 191, number: 10, valueCondition: .increasedBy(8))
        let changed = MIDITrigger(command: 191, number: 10, valueCondition: .changedBy(5))

        let first = recognizer.recognize(.init(command: 191, number: 10, value: 40), trigger: increased)
        let enoughIncrease = recognizer.recognize(.init(command: 191, number: 10, value: 50), trigger: increased)
        let smallIncrease = recognizer.recognize(.init(command: 191, number: 10, value: 53), trigger: increased)
        let enoughChange = recognizer.recognize(.init(command: 191, number: 10, value: 47), trigger: changed)

        #expect(!first)
        #expect(enoughIncrease)
        #expect(!smallIncrease)
        #expect(enoughChange)
    }
}
