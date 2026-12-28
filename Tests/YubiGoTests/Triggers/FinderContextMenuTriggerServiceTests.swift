import Testing
@testable import YubiGoCore

@Suite struct FinderContextMenuTriggerServiceTests {
    @Test func buildsBTTFinderContextVariables() {
        let event = FinderContextMenuTriggerEvent(targetPath: "/Users/me/Desktop",
                                                  selectedItemPaths: [
                                                    "/Users/me/Desktop/a.txt",
                                                    "/Users/me/Desktop/b.txt",
                                                  ],
                                                  triggeredUUID: "menu-1")

        #expect(FinderContextMenuTriggerService.variables(for: event) == [
            "BTTFinderContextMenuTargetPath": "/Users/me/Desktop",
            "BTTFinderContextMenuSelectedItemPaths": "/Users/me/Desktop/a.txt;;/Users/me/Desktop/b.txt",
            "BTTFinderContextMenuTriggeredUUID": "menu-1",
        ])
    }
}
