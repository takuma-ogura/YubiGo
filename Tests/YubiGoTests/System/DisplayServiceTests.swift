import Testing
@testable import YubiGoCore

@Suite struct DisplayServiceTests {
    @Test func findsDisplayConnectAndDisconnectEventsFromSnapshots() {
        let previous = DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
            DisplayInfo(id: 2, name: "Studio Display"),
        ])
        let current = DisplaySnapshot(displays: [
            DisplayInfo(id: 1, name: "Built-in"),
            DisplayInfo(id: 3, name: "Projector"),
        ])

        let events = DisplayService.events(previous: previous, current: current)

        #expect(events.contains(DisplayEvent(kind: .connected, display: DisplayInfo(id: 3, name: "Projector"))))
        #expect(events.contains(DisplayEvent(kind: .disconnected, display: DisplayInfo(id: 2, name: "Studio Display"))))
    }
}
