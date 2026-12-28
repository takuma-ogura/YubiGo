import CoreGraphics
import Testing
@testable import YubiGoCore

@Suite struct ScreenPointerRecognizerTests {
    @Test func recognizesCornerAndEdgeEnterLeave() {
        var recognizer = ScreenPointerRecognizer()
        let frame = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let toTopLeft = ScreenPointerTrigger(target: .topLeftCorner, phase: .enter)
        let awayTopLeft = ScreenPointerTrigger(target: .topLeftCorner, phase: .leave)
        let toLeftEdge = ScreenPointerTrigger(target: .leftEdge, phase: .enter)

        #expect(recognizer.recognize(location: CGPoint(x: 20, y: 20), screenFrame: frame, time: 0, isDragging: false, trigger: toTopLeft) == false)
        #expect(recognizer.recognize(location: CGPoint(x: 2, y: 2), screenFrame: frame, time: 0.1, isDragging: false, trigger: toTopLeft) == true)
        #expect(recognizer.recognize(location: CGPoint(x: 3, y: 3), screenFrame: frame, time: 0.2, isDragging: false, trigger: toTopLeft) == false)
        #expect(recognizer.recognize(location: CGPoint(x: 20, y: 20), screenFrame: frame, time: 0.3, isDragging: false, trigger: awayTopLeft) == true)
        #expect(recognizer.recognize(location: CGPoint(x: 1, y: 400), screenFrame: frame, time: 0.4, isDragging: false, trigger: toLeftEdge) == true)
    }

    @Test func appliesDelayAndDraggingRules() {
        var recognizer = ScreenPointerRecognizer()
        let frame = CGRect(x: 0, y: 0, width: 1000, height: 800)
        let delayed = ScreenPointerTrigger(target: .rightEdge, phase: .enter, repeatDelay: 0.5)
        let blockedDrag = ScreenPointerTrigger(target: .bottomRightCorner, phase: .enter, allowDragging: false)
        let allowedDrag = ScreenPointerTrigger(target: .bottomRightCorner, phase: .enter, allowDragging: true)

        #expect(recognizer.recognize(location: CGPoint(x: 998, y: 400), screenFrame: frame, time: 1.0, isDragging: false, trigger: delayed) == false)
        #expect(recognizer.recognize(location: CGPoint(x: 998, y: 400), screenFrame: frame, time: 1.6, isDragging: false, trigger: delayed) == true)
        #expect(recognizer.recognize(location: CGPoint(x: 998, y: 798), screenFrame: frame, time: 2.0, isDragging: true, trigger: blockedDrag) == false)
        #expect(recognizer.recognize(location: CGPoint(x: 998, y: 798), screenFrame: frame, time: 2.1, isDragging: true, trigger: allowedDrag) == true)
    }
}
