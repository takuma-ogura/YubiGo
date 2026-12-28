import AppKit

@MainActor public enum ApplicationMenu {
    public static func make(language: AppLanguage) -> NSMenu {
        let strings = AppStrings(language: language)
        let ja = strings.isJapanese
        let menu = NSMenu()
        func submenu(_ title: String) -> NSMenu {
            let child = NSMenu(title: title)
            menu.addItem(withTitle: title, action: nil, keyEquivalent: "").submenu = child
            return child
        }

        let app = submenu("YubiGo!")
        app.addItem(withTitle: strings.about, action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        app.addItem(.separator())
        app.addItem(withTitle: ja ? "YubiGo! を隠す" : "Hide YubiGo!", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(.separator())
        app.addItem(withTitle: ja ? "YubiGo! を終了" : "Quit YubiGo!", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        let file = submenu(ja ? "ファイル" : "File")
        file.addItem(withTitle: ja ? "閉じる" : "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let edit = submenu(ja ? "編集" : "Edit")
        edit.addItem(withTitle: ja ? "取り消す" : "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: ja ? "やり直す" : "Redo", action: Selector(("redo:")), keyEquivalent: "z")
            .keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(.separator())
        edit.addItem(withTitle: ja ? "カット" : "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: ja ? "コピー" : "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: ja ? "ペースト" : "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: ja ? "すべてを選択" : "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        return menu
    }
}
