import Testing
@testable import YubiGoCore

@Suite struct WiFiRecognizerTests {
    @Test func recognizesConnectAndDisconnectTransitions() {
        var recognizer = WiFiRecognizer()
        let connect = WiFiTrigger(kind: .connected, ssid: "Studio")
        let disconnect = WiFiTrigger(kind: .disconnected, ssid: "Studio")
        let initial = recognizer.recognize(WiFiState(ssid: nil), trigger: connect)
        let connected = recognizer.recognize(WiFiState(ssid: "Studio"), trigger: connect)
        let unchanged = recognizer.recognize(WiFiState(ssid: "Studio"), trigger: connect)
        let disconnected = recognizer.recognize(WiFiState(ssid: nil), trigger: disconnect)

        #expect(!initial)
        #expect(connected)
        #expect(!unchanged)
        #expect(disconnected)
    }

    @Test func wildcardMatchesAnySSIDTransition() {
        var recognizer = WiFiRecognizer()
        let initial = recognizer.recognize(WiFiState(ssid: nil), trigger: WiFiTrigger(kind: .connected, ssid: "*"))
        let connected = recognizer.recognize(WiFiState(ssid: "Office"), trigger: WiFiTrigger(kind: .connected, ssid: "*"))
        let switched = recognizer.recognize(WiFiState(ssid: "Cafe"), trigger: WiFiTrigger(kind: .disconnected, ssid: "*"))

        #expect(!initial)
        #expect(connected)
        #expect(switched)
    }
}
