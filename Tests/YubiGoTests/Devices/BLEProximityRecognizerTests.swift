import Testing
@testable import YubiGoCore

@Suite struct BLEProximityRecognizerTests {
    @Test func recognizesCloseAwayOutOfRangeAndInRangeAgain() {
        var recognizer = BLEProximityRecognizer()
        let device = BLEProximityDevice(identifier: "beacon-1", name: "Beacon")
        let triggers = [
            BLEProximityTrigger(kind: .comeClose, identifier: "beacon-1", nearRSSI: -70, awayRSSI: -78, outOfRangeTimeout: 5),
            BLEProximityTrigger(kind: .goAway, identifier: "beacon-1", nearRSSI: -70, awayRSSI: -78, outOfRangeTimeout: 5),
            BLEProximityTrigger(kind: .outOfRange, identifier: "beacon-1", nearRSSI: -70, awayRSSI: -78, outOfRangeTimeout: 5),
            BLEProximityTrigger(kind: .inRangeAgain, identifier: "beacon-1", nearRSSI: -70, awayRSSI: -78, outOfRangeTimeout: 5),
        ]

        #expect(recognizer.events(for: BLEProximitySample(device: device, rssi: -82, time: 0), triggers: triggers).isEmpty)
        #expect(recognizer.events(for: BLEProximitySample(device: device, rssi: -69, time: 1), triggers: triggers).map(\.kind) == [.comeClose])
        #expect(recognizer.events(for: BLEProximitySample(device: device, rssi: -79, time: 2), triggers: triggers).map(\.kind) == [.goAway])
        #expect(recognizer.outOfRangeEvents(now: 8, triggers: triggers).map(\.kind) == [.outOfRange])
        #expect(recognizer.events(for: BLEProximitySample(device: device, rssi: -76, time: 9), triggers: triggers).map(\.kind) == [.inRangeAgain])
    }

    @Test func matchesIdentifierNameAndKind() {
        let recognizer = BLEProximityRecognizer()
        let event = BLEProximityEvent(kind: .comeClose,
                                      device: BLEProximityDevice(identifier: "uuid-1", name: "Office Beacon"))
        let trigger = BLEProximityTrigger(kind: .comeClose,
                                          identifier: "uuid-1",
                                          namePattern: "Office.*")

        #expect(recognizer.recognize(event, trigger: trigger))
        #expect(!recognizer.recognize(BLEProximityEvent(kind: .goAway, device: event.device), trigger: trigger))
        #expect(!recognizer.recognize(event, trigger: BLEProximityTrigger(kind: .comeClose, identifier: "other")))
    }
}
