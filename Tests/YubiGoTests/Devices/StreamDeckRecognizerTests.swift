import Testing
@testable import YubiGoCore

@Suite struct StreamDeckRecognizerTests {
    @Test func mapsButtonsTouchAndDockSwipes() {
        let recognizer = StreamDeckRecognizer()

        #expect(recognizer.gesture(for: .button) == .streamDeckButton)
        #expect(recognizer.gesture(for: .touchLCD) == .streamDeckTouchLCD)
        #expect(recognizer.gesture(for: .dockSwipeToLeftHalf) == .streamDeckDockSwipeToLeftHalf)
        #expect(recognizer.gesture(for: .dockSwipeToRightHalf) == .streamDeckDockSwipeToRightHalf)
    }

    @Test func mapsDialInputsByIndex() {
        let recognizer = StreamDeckRecognizer()

        #expect(recognizer.gesture(for: .dialRotateLeft(1)) == .streamDeckDial1RotateLeft)
        #expect(recognizer.gesture(for: .dialRotateRight(2)) == .streamDeckDial2RotateRight)
        #expect(recognizer.gesture(for: .dialPress(3)) == .streamDeckDial3Press)
        #expect(recognizer.gesture(for: .dialDoublePress(4)) == .streamDeckDial4DoublePress)
        #expect(recognizer.gesture(for: .dialRotateLeft(0)) == nil)
        #expect(recognizer.gesture(for: .dialRotateRight(5)) == nil)
    }

    @Test func matchesStreamDeckMetadataAndPhase() {
        let recognizer = StreamDeckRecognizer()
        let trigger = StreamDeckTrigger(gesture: .streamDeckButton,
                                        phase: .longPress,
                                        uuid: "button-1",
                                        name: "Build",
                                        deviceSerial: "SN-1",
                                        row: 2,
                                        column: 3)

        #expect(recognizer.recognize(StreamDeckEvent(input: .button,
                                                    phase: .longPress,
                                                    uuid: "button-1",
                                                    name: "Build",
                                                    deviceSerial: "SN-1",
                                                    row: 2,
                                                    column: 3),
                                     trigger: trigger))
        #expect(!recognizer.recognize(StreamDeckEvent(input: .button,
                                                     phase: .standard,
                                                     uuid: "button-1",
                                                     name: "Build",
                                                     deviceSerial: "SN-1",
                                                     row: 2,
                                                     column: 3),
                                      trigger: trigger))
    }
}
