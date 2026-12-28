import Testing
@testable import YubiGoCore

@Suite struct InputSourceServiceTests {
    @Test func buildsInputSourceEventFromCurrentValues() {
        #expect(InputSourceService.event(name: "ABC",
                                         identifier: "com.apple.keylayout.ABC") == InputSourceEvent(
                                            name: "ABC",
                                            identifier: "com.apple.keylayout.ABC"
                                         ))
    }
}
