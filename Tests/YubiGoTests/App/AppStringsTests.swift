import Testing
@testable import YubiGoCore

@Suite struct AppStringsTests {
    @Test func displayModeExplainsWhereToFindTheApp() {
        let ja = AppStrings(language: .japanese)
        let en = AppStrings(language: .english)
        #expect(ja.displayMode == "表示モード")
        #expect(en.displayMode == "Display Mode")
        #expect(ja.displayOption(showInDock: true) == "アプリとして表示")
        #expect(ja.displayOption(showInDock: false) == "ランチャーにのみ表示")
        #expect(en.displayOption(showInDock: true) == "Standard")
        #expect(en.displayOption(showInDock: false) == "Launcher")
        #expect(ja.displayHint(showInDock: true).contains("Dockと⌘Tabにも表示"))
        #expect(ja.displayHint(showInDock: false).contains("メニューバーにのみ表示"))
        #expect(en.displayHint(showInDock: true).contains("app switcher"))
        #expect(en.displayHint(showInDock: false).contains("Hidden from Dock"))
    }

    @Test func usesJapaneseForJapanesePreferredLanguage() {
        let strings = AppStrings(preferredLanguages: ["ja-JP"])

        #expect(strings.speedTab == "速度")
        #expect(strings.addRule == "ルール追加")
    }

    @Test func usesEnglishForNonJapanesePreferredLanguage() {
        let strings = AppStrings(preferredLanguages: ["en-US"])

        #expect(strings.speedTab == "SPEED")
        #expect(strings.addRule == "ADD RULE")
    }

    @Test func languageOverrideBeatsPreferredLanguage() {
        #expect(AppStrings(language: .english, preferredLanguages: ["ja-JP"]).settings == "SETTINGS")
        #expect(AppStrings(language: .japanese, preferredLanguages: ["en-US"]).settings == "設定")
    }

    @Test func exposesGestureEditorMessagesInBothLanguages() {
        #expect(AppStrings(language: .japanese).requiredModifiers == "必須キー")
        #expect(AppStrings(language: .japanese).duplicateRule == "同じジェスチャーは既に登録されています")
        #expect(AppStrings(language: .english).requiredModifiers == "REQUIRED KEYS")
        #expect(AppStrings(language: .english).duplicateRule == "This gesture is already registered")
    }

    @Test func localizesScrollGesturesAndModifierHint() {
        let japanese = AppStrings(language: .japanese)
        let english = AppStrings(language: .english)

        #expect(japanese.gestureName(.trackpadScrollUp) == "トラックパッド 上へスクロール")
        #expect(japanese.gestureName(.magicMouseScrollDown) == "Magic Mouse 下へスクロール")
        #expect(english.gestureName(.trackpadScrollUp) == "Trackpad Scroll Up")
        #expect(english.gestureName(.magicMouseScrollDown) == "Magic Mouse Scroll Down")
        #expect(japanese.scrollModifierHint == "スクロールジェスチャーには修飾キーが必要です")
        #expect(english.scrollModifierHint == "Scroll gestures require a modifier key")
    }

    @Test func exposesPresetImportMessagesInBothLanguages() {
        let japanese = AppStrings(language: .japanese)
        let english = AppStrings(language: .english)

        #expect(japanese.bttSettings == "BetterTouchToolから移行")
        #expect(japanese.importFromFile == "ファイル")
        #expect(japanese.importResult(2) == "2件を読み込みました")
        #expect(japanese.importResult(0) == "新しいジェスチャーはありません")
        #expect(japanese.importFailed == "読み込みに失敗しました")
        #expect(japanese.saveFailed == "設定を保存できませんでした")
        #expect(japanese.importSummary(added: 1, retained: 2, skipped: 3) == "BTT設定の読み込み\n追加: 1件\n既存: 2件\nスキップ: 3件")
        #expect(english.bttSettings == "Migrate from BetterTouchTool")
        #expect(english.importFromFile == "FILE")
        #expect(english.importResult(1) == "Imported 1 gesture")
        #expect(english.importResult(2) == "Imported 2 gestures")
        #expect(english.importResult(0) == "No new gestures")
        #expect(english.importFailed == "Import failed")
        #expect(english.saveFailed == "Could not save settings")
        #expect(english.importSummary(added: 1, retained: 2, skipped: 3) == "BTT import\nAdded: 1\nKept: 2\nSkipped: 3")
    }

    @Test func namesGestureDisplayAndEveryColorInBothLanguages() {
        let japanese = AppStrings(language: .japanese)
        let english = AppStrings(language: .english)

        #expect(japanese.showGestures == "ジェスチャーを表示")
        #expect(english.showGestures == "Show Gestures")
        #expect(FingerGlowColor.allCases.map(japanese.colorName) == ["オレンジ", "イエロー", "グリーン", "ブルー", "パープル", "ピンク"])
        #expect(FingerGlowColor.allCases.map(english.colorName) == ["Orange", "Yellow", "Green", "Blue", "Purple", "Pink"])
    }
}
