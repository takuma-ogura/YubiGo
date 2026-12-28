import Testing
@testable import YubiGoCore

struct SurfaceItemTriggerRecognizerTests {
    @Test func matchesSurfaceUUIDAndOptionalName() {
        let recognizer = SurfaceItemTriggerRecognizer()
        let event = SurfaceItemTriggerEvent(surface: .floatingMenu, uuid: "item-1", name: "Open")

        #expect(recognizer.recognize(event, trigger: SurfaceItemTrigger(surface: .floatingMenu, uuid: "item-1")))
        #expect(recognizer.recognize(event, trigger: SurfaceItemTrigger(surface: .floatingMenu, name: "Open")))
        #expect(!recognizer.recognize(event, trigger: SurfaceItemTrigger(surface: .notchBar, uuid: "item-1")))
        #expect(!recognizer.recognize(event, trigger: SurfaceItemTrigger(surface: .floatingMenu, uuid: "item-2")))
        #expect(!recognizer.recognize(event, trigger: SurfaceItemTrigger(surface: .floatingMenu, name: "Close")))
    }
}
