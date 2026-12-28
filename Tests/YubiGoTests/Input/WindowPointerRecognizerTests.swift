import Testing
@testable import YubiGoCore

@Suite struct WindowPointerRecognizerTests {
    @Test func recognizesWindowButtonClicks() {
        let recognizer = WindowPointerRecognizer()
        let close = WindowPointerTrigger(target: .redWindowButton, click: .left)
        let rightZoom = WindowPointerTrigger(target: .greenWindowButton, click: .right)
        let otherFullScreen = WindowPointerTrigger(target: .fullScreenButton, click: .other)

        #expect(recognizer.recognize(target: .redWindowButton, buttonNumber: 0, clickCount: 1, trigger: close))
        #expect(recognizer.recognize(target: .greenWindowButton, buttonNumber: 1, clickCount: 1, trigger: rightZoom))
        #expect(recognizer.recognize(target: .fullScreenButton, buttonNumber: 2, clickCount: 1, trigger: otherFullScreen))
        #expect(!recognizer.recognize(target: .redWindowButton, buttonNumber: 1, clickCount: 1, trigger: close))
    }

    @Test func recognizesDoubleClickTargetsAndAXDescriptions() {
        let recognizer = WindowPointerRecognizer()
        let titlebar = WindowPointerTrigger(target: .titlebar, click: .doubleLeft)
        let menuBar = WindowPointerTrigger(target: .menuBar, click: .doubleLeft)

        #expect(recognizer.recognize(target: .titlebar, buttonNumber: 0, clickCount: 2, trigger: titlebar))
        #expect(recognizer.recognize(target: .menuBar, buttonNumber: 0, clickCount: 2, trigger: menuBar))
        #expect(!recognizer.recognize(target: .titlebar, buttonNumber: 0, clickCount: 1, trigger: titlebar))
        #expect(WindowPointerTarget(role: "AXButton", subrole: "AXCloseButton", title: nil) == .redWindowButton)
        #expect(WindowPointerTarget(role: "AXMenuBarItem", subrole: nil, title: nil) == .menuBar)
        #expect(WindowPointerTarget(role: "AXGroup", subrole: "AXTitleBar", title: nil) == .titlebar)
    }
}
