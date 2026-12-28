import Testing
@testable import YubiGoCore

@Suite struct AudioDeviceServiceTests {
    @Test func emitsOnlyWhenDefaultDeviceActuallyChanges() {
        #expect(AudioDeviceService.event(kind: .outputChanged,
                                         previousDeviceID: 10,
                                         currentDeviceID: 10) == nil)
        #expect(AudioDeviceService.event(kind: .outputChanged,
                                         previousDeviceID: 10,
                                         currentDeviceID: 11) == AudioDeviceEvent(kind: .outputChanged,
                                                                                 previousDeviceID: 10,
                                                                                 currentDeviceID: 11))
        #expect(AudioDeviceService.event(kind: .inputChanged,
                                         previousDeviceID: nil,
                                         currentDeviceID: 12) == AudioDeviceEvent(kind: .inputChanged,
                                                                                 previousDeviceID: nil,
                                                                                 currentDeviceID: 12))
    }
}
