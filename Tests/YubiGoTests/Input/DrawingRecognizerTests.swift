import CoreGraphics
import Testing
@testable import YubiGoCore

@Suite struct DrawingRecognizerTests {
    @Test func recognizesSimilarUnistrokeTemplate() {
        let recognizer = DrawingRecognizer(templates: [
            .init(name: "right", points: line(from: .init(x: 0, y: 0), to: .init(x: 1, y: 0))),
        ])

        let match = recognizer.recognize(line(from: .init(x: 0.1, y: 0.2), to: .init(x: 0.9, y: 0.24)))

        #expect(match?.name == "right")
        #expect((match?.score ?? 0) >= 0.7)
    }

    @Test func rejectsDifferentUnistrokeTemplate() {
        let recognizer = DrawingRecognizer(templates: [
            .init(name: "right", points: line(from: .init(x: 0, y: 0), to: .init(x: 1, y: 0))),
        ])

        let match = recognizer.recognize(line(from: .init(x: 0.5, y: 0), to: .init(x: 0.5, y: 1)), minimumScore: 0.7)

        #expect(match == nil)
    }

    @Test func rejectsReversedTemplateWhenDirectionMatters() {
        let recognizer = DrawingRecognizer(templates: [
            .init(name: "right", points: line(from: .init(x: 0, y: 0), to: .init(x: 1, y: 0))),
        ])

        let match = recognizer.recognize(line(from: .init(x: 1, y: 0), to: .init(x: 0, y: 0)))

        #expect(match == nil)
    }

    @Test func recognizesReversedTemplateWhenDirectionDoesNotMatter() {
        let recognizer = DrawingRecognizer(templates: [
            .init(name: "line", points: line(from: .init(x: 0, y: 0), to: .init(x: 1, y: 0)), directionMatters: false),
        ])

        let match = recognizer.recognize(line(from: .init(x: 1, y: 0), to: .init(x: 0, y: 0)))

        #expect(match?.name == "line")
        #expect((match?.score ?? 0) >= 0.7)
    }
}

private func line(from start: CGPoint, to end: CGPoint) -> [CGPoint] {
    (0...8).map { index in
        let t = CGFloat(index) / 8
        return CGPoint(x: start.x + (end.x - start.x) * t,
                       y: start.y + (end.y - start.y) * t)
    }
}
