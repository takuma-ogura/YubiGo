import AppKit
import Testing
@testable import YubiGoCore

@MainActor struct ApplicationMenuTests {
    @Test func standardCommandsUseTheResponderChainWithoutSettings() throws {
        let menu = ApplicationMenu.make(language: .english)
        let items = menu.items.compactMap(\.submenu).flatMap(\.items).filter { !$0.isSeparatorItem }
        let commands = [
            "orderFrontStandardAboutPanel:": "", "hide:": "h", "terminate:": "q",
            "performClose:": "w", "undo:": "z", "redo:": "z",
            "cut:": "x", "copy:": "c", "paste:": "v", "selectAll:": "a",
        ]
        #expect(items.count == commands.count)
        for (name, key) in commands {
            let item = try #require(items.first { $0.action == NSSelectorFromString(name) })
            #expect(item.target == nil)
            #expect(item.keyEquivalent == key)
            if !key.isEmpty {
                #expect(item.keyEquivalentModifierMask == (name == "redo:" ? [.command, .shift] : [.command]))
            }
        }
    }

    @Test func menuTitlesFollowAppLanguage() {
        let ja = ApplicationMenu.make(language: .japanese)
        let en = ApplicationMenu.make(language: .english)
        #expect(ja.items.compactMap { $0.submenu?.title } == ["YubiGo!", "ファイル", "編集"])
        #expect(en.items.compactMap { $0.submenu?.title } == ["YubiGo!", "File", "Edit"])
        #expect(ja.items.first?.submenu?.items.first?.title == "YubiGo! について")
        #expect(en.items.first?.submenu?.items.first?.title == "About YubiGo!")
    }
}
