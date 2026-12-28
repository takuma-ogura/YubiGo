import AppKit
import Testing
@testable import YubiGoCore

@MainActor struct MenuBarIconTests {
    @Test func loadsTemplateAtStatusBarSize() throws {
        let icon = try #require(AppResources.menuBarIcon)
        #expect(icon.isValid)
        #expect(icon.isTemplate)
        #expect(icon.size == NSSize(width: 18, height: 18))
    }
}
