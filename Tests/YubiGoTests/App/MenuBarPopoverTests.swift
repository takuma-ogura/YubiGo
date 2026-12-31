import AppKit
import SwiftUI
import Testing
@testable import YubiGoCore

@MainActor struct MenuBarPopoverTests {
    @Test func displayCardsFitAboveMigrationAndReflectDockPreference() throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        for visible in [true, false] {
            defaults.set(visible, forKey: AppState.showInDockKey)
            let view = PopoverView(state: AppState(defaults: defaults), onSync: {})
            let page = view.settingsPage.frame(width: 520).fixedSize(horizontal: false, vertical: true)
            let image = try #require(ImageRenderer(content: page).cgImage)
            #expect(image.height <= 218)
            let pixels = NSBitmapImageRep(cgImage: image)
            // The left column contains just the centered label in either mode.
            for y in [107..<124, 155..<174] {
                #expect(y.allSatisfy { row in
                    (28..<208).allSatisfy { pixels.colorAt(x: $0, y: row)?.alphaComponent == 0 }
                })
            }
            // The selected border moves between the two previews. Import remains below both.
            func orange(_ x: Int, _ y: Int) throws -> Bool {
                let color = try #require(pixels.colorAt(x: x, y: y))
                return color.alphaComponent > 0.9 && color.redComponent > color.greenComponent
                    && color.greenComponent > color.blueComponent
            }
            #expect(try orange(220, 140) == visible)
            #expect(try orange(361, 140) != visible)
            #expect(try orange(232, 198))
        }
    }

    @Test func openPanelKeepsPopoverOpenAndRestoresDismissalOnCancelAndAccept() {
        _ = NSApplication.shared
        let popover = NSPopover()
        popover.behavior = .transient
        for response in [NSApplication.ModalResponse.cancel, .OK] {
            let result = MenuBarController.withOpenPanel(in: popover) {
                #expect(popover.behavior == .applicationDefined)
                return response
            }
            #expect(result == response)
            #expect(popover.behavior == .transient)
        }
    }

    @Test func horizontalSwipeAdvancesOncePerContactAndNeverWraps() {
        var swipe = TabSwipe()
        #expect(swipe.update(.began, x: -12, y: 2) == nil)
        #expect(swipe.update(.changed, x: -24, y: 1) == .next)
        #expect(swipe.update(.changed, x: -120, y: 0) == nil)
        #expect(swipe.update(.ended, x: -90, y: 0) == nil)
        #expect(swipe.update(.began, x: 40, y: 0) == .previous)
        #expect(PopoverTab.gestures.neighbor(.previous) == nil)
        #expect(PopoverTab.gestures.neighbor(.next) == .speed)
        #expect(PopoverTab.speed.neighbor(.next) == .settings)
        #expect(PopoverTab.settings.neighbor(.previous) == .speed)
        #expect(PopoverTab.settings.neighbor(.next) == nil)
    }

    @Test func verticalScrollNoiseAndMomentumDoNotSwitchTabs() {
        var swipe = TabSwipe()
        #expect(swipe.update(.began, x: 3, y: 12) == nil)
        #expect(swipe.update(.changed, x: 80, y: 1) == nil)
        #expect(swipe.update(.began, x: 24, y: 0) == nil)
        #expect(swipe.update(.cancelled, x: 0, y: 0) == nil)
        #expect(swipe.update(.changed, x: 24, y: 0) == nil)
        #expect(swipe.update([], x: 120, y: 0) == nil)
        #expect(swipe.update(.began, x: 70, y: 0, momentum: .began) == nil)
        #expect(swipe.update(.began, x: 40, y: 35) == nil)
    }

    @Test func gesturesOpenFirstWithOrangeUnderlineAndTransparentContent() throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let view = PopoverView(state: AppState(defaults: defaults), onSync: {})
        let image = try #require(ImageRenderer(content: view).cgImage)
        #expect(image.width == 520 && image.height == 260)
        let pixels = NSBitmapImageRep(cgImage: image)
        let line = try #require(pixels.colorAt(x: 76, y: 40))
        let rgb = [line.redComponent, line.greenComponent, line.blueComponent]
        #expect(rgb.map { Int(($0 * 255).rounded()) } == [0xF0, 0x5D, 0x32])
        #expect(pixels.colorAt(x: 12, y: 60)?.alphaComponent == 0)
        // The Add Rule button distinguishes the gestures page from the speed page.
        let addRule = try #require(pixels.colorAt(x: 420, y: 68))
        #expect(addRule.alphaComponent == 1 && addRule.redComponent > addRule.greenComponent)
        #expect(pixels.colorAt(x: 414, y: 57)?.alphaComponent == 0)
        #expect(pixels.colorAt(x: 328, y: 57)?.alphaComponent == 0)
    }

    @Test(arguments: [(4, 260), (5, 292), (10, 482), (11, 489), (40, 489)])
    func ruleListGrowsWithRulesUpToLimit(count: Int, height: Int) throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        state.gestureProfile = GestureProfile(rules: GestureKind.allCases.prefix(count).map {
            GestureRule(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                        gesture: $0, action: .keyboardShortcut([.command, .keyT]))
        })
        let image = try #require(ImageRenderer(content: PopoverView(state: state, onSync: {})).cgImage)
        #expect(image.width == 520 && image.height == height)
    }

    /// 高さは一段で飛ばず、途中の大きさを通って変わる。
    @Test(.enabled(if: !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion))
    func popoverHeightAnimatesWhenTabOrRuleCountChanges() async throws {
        _ = NSApplication.shared
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        func rules(_ count: Int) -> GestureProfile {
            GestureProfile(rules: GestureKind.allCases.prefix(count).map {
                GestureRule(appName: "Google Chrome", appBundleID: "com.google.Chrome",
                            gesture: $0, action: .keyboardShortcut([.command, .keyT]))
            })
        }
        state.gestureProfile = rules(10)
        var heights: [CGFloat] = []
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 482),
                              styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.alphaValue = 0
        window.contentView = NSHostingView(rootView: PopoverView(
            state: state, onSync: {}, onResize: { heights.append($0.height) }
        ))
        window.orderFrontRegardless()
        defer { window.close() }

        func change(to height: CGFloat, _ action: () -> Void) async throws {
            heights = []
            action()
            for _ in 0..<100 where heights.last != height { try await Task.sleep(for: .milliseconds(20)) }
            #expect(heights.last == height)
            #expect(heights.contains { $0 > 260 && $0 < 482 })
        }
        for _ in 0..<100 where heights.last != 482 { try await Task.sleep(for: .milliseconds(20)) }
        try await change(to: 260) { NotificationCenter.default.post(name: .metalPopoverTabSwipe, object: TabSwipe.Direction.next) }
        try await change(to: 482) { NotificationCenter.default.post(name: .metalPopoverTabSwipe, object: TabSwipe.Direction.previous) }
        try await change(to: 260) { state.gestureProfile = rules(3) }
    }

    @Test func anchorIsIndependentAndDoesNotInterceptMenuBarClicks() {
        _ = NSApplication.shared
        let button = NSRect(x: 850, y: 850, width: 38, height: 30)
        let panel = MenuBarController.makePopoverAnchor(
            buttonFrame: button, screenFrame: NSRect(x: 0, y: 0, width: 1440, height: 880)
        )

        #expect(panel.frame.midX == button.midX)
        #expect(panel.frame.maxY == button.minY)
        #expect(panel.parent == nil)
        #expect(panel.styleMask.contains(.nonactivatingPanel))
        #expect(panel.ignoresMouseEvents)
        #expect(!panel.isOpaque && !panel.hasShadow && panel.backgroundColor == .clear)
        #expect(!panel.hidesOnDeactivate)
        #expect(panel.collectionBehavior.contains([.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary]))
    }

    @Test func anchorStaysInsideTheClickedDisplayAtScreenEdges() {
        _ = NSApplication.shared
        let screen = NSRect(x: -1440, y: -100, width: 1440, height: 880)
        let panel = MenuBarController.makePopoverAnchor(
            buttonFrame: NSRect(x: -10, y: 790, width: 24, height: 22), screenFrame: screen
        )

        #expect(screen.contains(panel.frame))
        #expect(panel.frame.maxX == screen.maxX)
        #expect(panel.frame.maxY == screen.maxY)
    }

    @Test func joinsFullScreenSpacesWithoutActivationBelowPopupMenus() {
        let window = makeWindow()
        window.collectionBehavior = [.primary, .fullScreenPrimary, .moveToActiveSpace, .ignoresCycle]

        MenuBarController.configurePopoverWindow(window)

        #expect(window.collectionBehavior.contains([.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary]))
        #expect(window.collectionBehavior.isDisjoint(with: [.moveToActiveSpace, .primary, .fullScreenPrimary]))
        #expect(window.collectionBehavior.contains(.ignoresCycle))
        #expect(window.level == .statusBar)
        #expect(window.level.rawValue < NSWindow.Level.popUpMenu.rawValue)
    }

    @Test func preservesAnExistingHigherWindowLevelAndReplacesIncompatibleFlags() {
        let window = makeWindow()
        window.collectionBehavior = [.auxiliary, .fullScreenNone, .transient]
        window.level = .popUpMenu

        MenuBarController.configurePopoverWindow(window)

        #expect(window.collectionBehavior.isDisjoint(with: [.auxiliary, .fullScreenNone]))
        #expect(window.collectionBehavior.contains(.transient))
        #expect(window.level == .popUpMenu)
    }

    private func makeWindow() -> NSWindow {
        _ = NSApplication.shared
        return NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                       backing: .buffered, defer: true)
    }
}
