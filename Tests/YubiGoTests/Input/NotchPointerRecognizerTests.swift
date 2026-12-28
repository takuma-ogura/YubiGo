import CoreGraphics
import Testing
@testable import YubiGoCore

@Suite struct NotchPointerRecognizerTests {
    @Test func recognizesNotchClicks() {
        let recognizer = NotchPointerRecognizer()
        let notch = CGRect(x: 450, y: 0, width: 100, height: 32)
        let click = NotchPointerTrigger(kind: .click)
        let doubleClick = NotchPointerTrigger(kind: .doubleClick)
        let rightClick = NotchPointerTrigger(kind: .rightClick)

        #expect(recognizer.recognize(location: CGPoint(x: 500, y: 10), notchRect: notch, menuBarRect: .zero, buttonNumber: 0, clickCount: 1, trigger: click))
        #expect(recognizer.recognize(location: CGPoint(x: 500, y: 10), notchRect: notch, menuBarRect: .zero, buttonNumber: 0, clickCount: 2, trigger: doubleClick))
        #expect(recognizer.recognize(location: CGPoint(x: 500, y: 10), notchRect: notch, menuBarRect: .zero, buttonNumber: 1, clickCount: 1, trigger: rightClick))
        #expect(!recognizer.recognize(location: CGPoint(x: 300, y: 10), notchRect: notch, menuBarRect: .zero, buttonNumber: 0, clickCount: 1, trigger: click))
    }

    @Test func recognizesMoveToAndAwayFromNotchAndMenubar() {
        var recognizer = NotchPointerRecognizer()
        let notch = CGRect(x: 450, y: 0, width: 100, height: 32)
        let menuBar = CGRect(x: 0, y: 0, width: 1000, height: 32)
        let toNotch = NotchPointerTrigger(kind: .moveToNotch)
        let awayNotch = NotchPointerTrigger(kind: .moveAwayFromNotch)
        let awayNotchAndMenubar = NotchPointerTrigger(kind: .moveAwayFromNotchAndMenubar)

        #expect(recognizer.recognizedTriggers(location: CGPoint(x: 500, y: 10), notchRect: notch, menuBarRect: menuBar, triggers: [toNotch]) == [toNotch])
        #expect(recognizer.recognizedTriggers(location: CGPoint(x: 600, y: 10), notchRect: notch, menuBarRect: menuBar, triggers: [awayNotch]) == [awayNotch])
        #expect(recognizer.recognizedTriggers(location: CGPoint(x: 500, y: 10), notchRect: notch, menuBarRect: menuBar, triggers: [toNotch]) == [toNotch])
        #expect(recognizer.recognizedTriggers(location: CGPoint(x: 600, y: 10), notchRect: notch, menuBarRect: menuBar, triggers: [awayNotchAndMenubar]).isEmpty)
        #expect(recognizer.recognizedTriggers(location: CGPoint(x: 600, y: 40), notchRect: notch, menuBarRect: menuBar, triggers: [awayNotchAndMenubar]) == [awayNotchAndMenubar])
    }
}
