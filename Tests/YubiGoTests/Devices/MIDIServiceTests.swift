import Testing
@testable import YubiGoCore

@Suite struct MIDIServiceTests {
    @Test func buildsMIDIVariables() {
        #expect(MIDIService.variables(for: MIDIEvent(command: 159,
                                                    number: 60,
                                                    value: 100,
                                                    channel: 1,
                                                    deviceName: "KeyLab mk3")) == [
            "BTTMIDICommand": "159",
            "BTTMIDINumber": "60",
            "BTTMIDIValue": "100",
            "BTTMIDIChannel": "1",
            "BTTMIDIDeviceName": "KeyLab mk3",
        ])
    }

    @Test func buildsRepeatPlanForHeldNoteOnOnly() {
        let trigger = MIDITrigger(command: 159,
                                  number: 60,
                                  repeatDelay: 0.25,
                                  repeatRate: 0.10)
        let actionPlan = MIDIActionPlan(action: .keyboardShortcut([.command, .keyT]),
                                        trigger: trigger)

        let repeatPlanResult = MIDIService.repeatPlan(
            for: MIDIEvent(command: 159, number: 60, value: 100),
            actionPlan: actionPlan
        )
        let zeroVelocity = MIDIService.repeatPlan(
            for: MIDIEvent(command: 159, number: 60, value: 0),
            actionPlan: actionPlan
        )
        let controlChange = MIDIService.repeatPlan(
            for: MIDIEvent(command: 191, number: 60, value: 100),
            actionPlan: actionPlan
        )

        #expect(repeatPlanResult == MIDIRepeatPlan(action: .keyboardShortcut([.command, .keyT]),
                                                   delay: 0.25,
                                                   rate: 0.10))
        #expect(zeroVelocity == nil)
        #expect(controlChange == nil)
    }

    @Test func parsesCoreMIDIChannelVoiceMessages() {
        let events = MIDIService.events(fromMIDIBytes: [
            0x90, 60, 100,
            0x80, 60, 0,
            0xB0, 10, 64,
            0xC0, 3,
            0xD0, 70,
            0xE0, 0, 64,
        ], deviceName: "KeyLab mk3")

        #expect(events == [
            MIDIEvent(command: 159, number: 60, value: 100, channel: 0, deviceName: "KeyLab mk3"),
            MIDIEvent(command: 143, number: 60, value: 0, channel: 0, deviceName: "KeyLab mk3"),
            MIDIEvent(command: 191, number: 10, value: 64, channel: 0, deviceName: "KeyLab mk3"),
            MIDIEvent(command: 207, number: 3, value: 0, channel: 0, deviceName: "KeyLab mk3"),
            MIDIEvent(command: 207, number: 0, value: 70, channel: 0, deviceName: "KeyLab mk3"),
            MIDIEvent(command: 239, number: 0, value: 64, channel: 0, deviceName: "KeyLab mk3"),
        ])
    }

    @Test func skipsSystemAndIncompleteMIDIBytes() {
        let events = MIDIService.events(fromMIDIBytes: [
            0xF8,
            0x90, 60,
            0x91, 64, 127,
        ], deviceName: "Pad")

        #expect(events == [
            MIDIEvent(command: 159, number: 64, value: 127, channel: 1, deviceName: "Pad"),
        ])
    }
}
