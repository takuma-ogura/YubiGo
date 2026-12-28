import Testing
@testable import YubiGoCore

@Suite struct DisplayRecognizerTests {
    @Test func recognizesConnectAndDisconnectTransitions() {
        var recognizer = DisplayRecognizer()
        let connect = DisplayTrigger(kind: .connected, namePattern: "Studio.*")
        let disconnect = DisplayTrigger(kind: .disconnected, namePattern: "Studio.*")

        let initial = recognizer.recognize(DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
        ]), trigger: connect)
        let connected = recognizer.recognize(DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
            DisplayInfo(id: 2, name: "Studio Display"),
        ]), trigger: connect)
        let unchanged = recognizer.recognize(DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
            DisplayInfo(id: 2, name: "Studio Display"),
        ]), trigger: connect)
        let disconnected = recognizer.recognize(DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
        ]), trigger: disconnect)

        #expect(initial == false)
        #expect(connected == true)
        #expect(unchanged == false)
        #expect(disconnected == true)
    }

    @Test func wildcardMatchesAnyDisplayName() {
        var recognizer = DisplayRecognizer()
        let initial = recognizer.recognize(DisplaySnapshot(displays: []),
                                           trigger: DisplayTrigger(kind: .connected))
        let connected = recognizer.recognize(DisplaySnapshot(displays: [
            DisplayInfo(id: 3, name: "Projector"),
        ]), trigger: DisplayTrigger(kind: .connected))

        #expect(initial == false)
        #expect(connected == true)
    }
}
