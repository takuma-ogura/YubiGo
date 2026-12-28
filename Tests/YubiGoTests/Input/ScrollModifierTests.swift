import Testing
@testable import YubiGoCore

@Suite struct ScrollModifierTests {
    @Test func appliesSpeedBlockReverseAndSwapModifiersInOrder() {
        var pipeline = ScrollModifierPipeline([
            .speed(horizontal: 2, vertical: 3),
            .reverse(horizontal: false, vertical: true),
            .swapAxes,
            .blockVertical,
        ])

        let output = pipeline.apply(.init(x: 4, y: 5, isContinuous: false, time: 1))

        #expect(output?.x == -15)
        #expect(output?.y == 0)
    }

    @Test func appliesAccelerationDominantAxisDeadZoneClampAndFixedTick() {
        var pipeline = ScrollModifierPipeline([
            .acceleration(horizontalStrength: 1, verticalStrength: 1),
            .dominantAxis(threshold: 2),
            .deadZone(horizontal: 3, vertical: 3),
            .clamp(maxHorizontal: 12, maxVertical: 12),
            .fixedTick(horizontal: 7, vertical: 9),
        ])

        let output = pipeline.apply(.init(x: 4, y: 1, isContinuous: false, time: 1))

        #expect(output?.x == 7)
        #expect(output?.y == 0)
    }

    @Test func deadZoneCanSuppressEntireScroll() {
        var pipeline = ScrollModifierPipeline([.deadZone(horizontal: 5, vertical: 5)])
        let output = pipeline.apply(.init(x: 3, y: 4, isContinuous: false, time: 1))

        #expect(output == nil)
    }

    @Test func debounceSuppressesEventsWithinTimeWindow() {
        var pipeline = ScrollModifierPipeline([.debounce(seconds: 0.05)])

        #expect(pipeline.apply(.init(x: 0, y: 1, isContinuous: false, time: 1.00)) != nil)
        #expect(pipeline.apply(.init(x: 0, y: 1, isContinuous: false, time: 1.03)) == nil)
        #expect(pipeline.apply(.init(x: 0, y: 1, isContinuous: false, time: 1.06)) != nil)
    }
}
