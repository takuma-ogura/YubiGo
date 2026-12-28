import Cocoa
import Testing
@testable import YubiGoCore

@Suite struct DidOpenURLServiceTests {
    @Test func extractsURLFromGetURLEvent() {
        let event = NSAppleEventDescriptor(
            eventClass: AEEventClass(kInternetEventClass),
            eventID: AEEventID(kAEGetURL),
            targetDescriptor: nil,
            returnID: AEReturnID(kAutoGenerateReturnID),
            transactionID: AETransactionID(kAnyTransactionID)
        )
        event.setParam(NSAppleEventDescriptor(string: "https://example.com/path"), forKeyword: keyDirectObject)

        #expect(DidOpenURLService.urlString(from: event) == "https://example.com/path")
    }
}
