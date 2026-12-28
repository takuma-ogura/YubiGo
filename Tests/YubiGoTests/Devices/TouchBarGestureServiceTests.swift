import Testing
@testable import YubiGoCore

@Suite struct TouchBarGestureServiceTests {
    @Test func mapsTouchBarSamplesToTouchFrame() {
        let frame = TouchBarTouchMapper.frame(samples: [
            TouchBarTouchSample(id: 7, x: -0.25, y: 0.20),
            TouchBarTouchSample(id: 8, x: 0.75, y: 1.25),
        ], time: 42.0)

        #expect(frame.time == 42.0)
        #expect(frame.device == .touchBar)
        #expect(frame.touches == [
            TouchPoint(id: 7, x: 0.0, y: 0.20),
            TouchPoint(id: 8, x: 0.75, y: 1.0),
        ])
    }
}
