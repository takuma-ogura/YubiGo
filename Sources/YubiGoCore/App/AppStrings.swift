import AppKit
import Foundation

public enum AppLanguage: String, CaseIterable, Codable, Sendable {
    case system
    case japanese
    case english
}

public struct AppStrings: Sendable {
    public let isJapanese: Bool

    public init(language: AppLanguage = .system,
                preferredLanguages: [String] = Locale.preferredLanguages) {
        isJapanese = switch language {
        case .system: preferredLanguages.first?.lowercased().hasPrefix("ja") == true
        case .japanese: true
        case .english: false
        }
    }

    public var speedTab: String { isJapanese ? "速度" : "SPEED" }
    public var gesturesTab: String { isJapanese ? "ジェスチャー" : "GESTURES" }
    public var settings: String { isJapanese ? "設定" : "SETTINGS" }
    public var cursorSpeed: String { isJapanese ? "カーソル速度" : "CURSOR SPEED" }
    public var scrollSpeed: String { isJapanese ? "スクロール速度" : "SCROLL SPEED" }
    public var language: String { isJapanese ? "言語" : "LANGUAGE" }
    var showGestures: String { isJapanese ? "ジェスチャーを表示" : "Show Gestures" }
    func colorName(_ color: FingerGlowColor) -> String {
        switch color {
        case .orange: isJapanese ? "オレンジ" : "Orange"
        case .yellow: isJapanese ? "イエロー" : "Yellow"
        case .green: isJapanese ? "グリーン" : "Green"
        case .blue: isJapanese ? "ブルー" : "Blue"
        case .purple: isJapanese ? "パープル" : "Purple"
        case .pink: isJapanese ? "ピンク" : "Pink"
        }
    }
    var displayMode: String { isJapanese ? "表示モード" : "Display Mode" }

    func displayOption(showInDock: Bool) -> String {
        if showInDock { return isJapanese ? "アプリとして表示" : "Standard" }
        return isJapanese ? "ランチャーにのみ表示" : "Launcher"
    }

    func displayHint(showInDock: Bool) -> String {
        if showInDock {
            return isJapanese ? "メニューバーに加えて、\nDockと⌘Tabにも表示します。"
                : "Also appears in the Dock and\nthe app switcher (⌘Tab)."
        }
        return isJapanese ? "メニューバーにのみ表示し、\nDockと⌘Tabから隠します。"
            : "Only appears in the menu bar.\nHidden from Dock and ⌘Tab."
    }

    public var bttSettings: String { isJapanese ? "BetterTouchToolから移行" : "Migrate from BetterTouchTool" }
    public var importFromBTT: String { isJapanese ? "読み込む" : "IMPORT" }
    public var importFromFile: String { isJapanese ? "ファイル" : "FILE" }
    public var rulesSuffix: String { isJapanese ? "件" : "RULES" }
    public var allApps: String { isJapanese ? "全アプリ" : "ALL APPS" }
    public var addApp: String { isJapanese ? "アプリ追加" : "ADD APP" }
    public var addRule: String { isJapanese ? "ルール追加" : "ADD RULE" }
    public var app: String { isJapanese ? "アプリ" : "APP" }
    public var gesture: String { isJapanese ? "ジェスチャー" : "GESTURE" }
    public var action: String { isJapanese ? "アクション" : "ACTION" }
    public var key: String { isJapanese ? "キー" : "SHORTCUT" }
    public var trackpad: String { isJapanese ? "トラックパッド" : "Trackpad" }
    public var magicMouse: String { "Magic Mouse" }
    public var requiredModifiers: String { isJapanese ? "必須キー" : "REQUIRED KEYS" }
    public var scrollModifierHint: String {
        isJapanese ? "スクロールジェスチャーには修飾キーが必要です" : "Scroll gestures require a modifier key"
    }
    public var duplicateRule: String { isJapanese ? "同じジェスチャーは既に登録されています" : "This gesture is already registered" }
    public var newRule: String { isJapanese ? "新規ルール" : "NEW RULE" }
    public var editRule: String { isJapanese ? "ルール編集" : "EDIT RULE" }
    public var cancel: String { isJapanese ? "取消" : "CANCEL" }
    public var save: String { isJapanese ? "保存" : "SAVE" }
    public var selected: String { isJapanese ? "選択中" : "SELECTED" }
    public var pressKeys: String { isJapanese ? "キーを入力" : "PRESS KEYS" }
    public var shortcutHint: String { isJapanese ? "Return で確定 · Esc で取消" : "RETURN ACCEPTS · ESC CANCELS" }
    public var edit: String { isJapanese ? "編集" : "EDIT" }
    public var delete: String { isJapanese ? "削除" : "DELETE" }
    public var about: String { isJapanese ? "YubiGo! について" : "About YubiGo!" }
    public var launchAtLogin: String { isJapanese ? "ログイン時に起動" : "Launch at Login" }
    public var showInDock: String { isJapanese ? "Dock に表示" : "Show in Dock" }
    public var reimportBTT: String { isJapanese ? "BTT設定を再インポート" : "Reimport BTT Settings" }
    public var quit: String { isJapanese ? "終了" : "Quit" }
    public var conflictTitle: String { isJapanese ? "競合するアプリが検出されました" : "Conflicting Apps Detected" }

    public func importResult(_ count: Int) -> String {
        count > 0
            ? (isJapanese ? "\(count)件を読み込みました" : "Imported \(count) gesture\(count == 1 ? "" : "s")")
            : (isJapanese ? "新しいジェスチャーはありません" : "No new gestures")
    }

    public var importFailed: String { isJapanese ? "読み込みに失敗しました" : "Import failed" }
    public var saveFailed: String { isJapanese ? "設定を保存できませんでした" : "Could not save settings" }
    public var ok: String { "OK" }

    public func importSummary(added: Int, retained: Int, skipped: Int) -> String {
        if isJapanese {
            return "BTT設定の読み込み\n追加: \(added)件\n既存: \(retained)件\nスキップ: \(skipped)件"
        }
        return "BTT import\nAdded: \(added)\nKept: \(retained)\nSkipped: \(skipped)"
    }

    var previewBTT: String { isJapanese ? "BTT設定の読み込みを確認" : "Review BTT Import" }
    var keepMetal: String { isJapanese ? "既存を優先して読み込む" : "Import and Keep Existing" }
    var preferBTT: String { isJapanese ? "BTTを優先して読み込む" : "Import and Prefer BTT" }

    func bttReport(_ summary: BTTImportSummary) -> String {
        let counts = isJapanese
            ? "追加 \(summary.added)件　既存 \(summary.retained)件　置換 \(summary.replaced)件\n競合 \(summary.conflicts)件　スキップ \(summary.skipped)件　無効 \(summary.disabled)件"
            : "Added \(summary.added) · Kept \(summary.retained) · Replaced \(summary.replaced)\nConflicts \(summary.conflicts) · Skipped \(summary.skipped) · Disabled \(summary.disabled)"
        if summary.removed > 0 {
            return counts + (isJapanese ? "\n削除した旧ルール \(summary.removed)件" : "\nRemoved legacy rules: \(summary.removed)")
        }
        return counts
    }

    func bttPreview(_ summary: BTTImportSummary) -> String {
        let count = summary.issues.compactMap(\.removing).count
        guard count > 0 else { return bttReport(summary) }
        return bttReport(summary) + (isJapanese
            ? "\nBTTを優先すると、置換に加えて旧ルールを\(count)件削除します。"
            : "\nPreferring BTT will also remove \(count) legacy rule(s).")
    }

    func bttIssue(_ issue: BTTImportIssue) -> String {
        let reason = switch issue.reason {
        case "inputConflict": isJapanese ? "競合" : "Conflict"
        case "legacyMapping": isJapanese ? "旧バージョンの割り当て候補" : "Possible legacy mapping"
        case "deviceScope": isJapanese ? "トラックパッド専用に変更" : "Limit to trackpad"
        case "duplicateInput": isJapanese ? "入力の重複" : "Duplicate input"
        case "disabled": isJapanese ? "無効" : "Disabled"
        case "emptyTrigger": isJapanese ? "入力とアクションが空" : "Missing input and action"
        case "unsupportedDevice": isJapanese ? "未対応のデバイス" : "Unsupported device"
        case "unsupportedModifiers": isJapanese ? "未対応の修飾キー" : "Unsupported modifiers"
        case "multipleActions": isJapanese ? "複数アクション" : "Multiple actions"
        default: isJapanese ? "未対応の入力・条件・アクション" : "Unsupported input, condition or action"
        }
        let detail = [issue.existing, issue.incoming].compactMap { $0 }.joined(separator: " → ")
        let title = "\(issue.appBundleID) · #\(issue.triggerType) · \(reason)"
        let description = detail.isEmpty ? title : "\(title)\n\(detail)"
        guard let removing = issue.removing else { return description }
        return description + (isJapanese ? "\nBTT優先時に削除　\(removing)" : "\nRemove if preferring BTT: \(removing)")
    }

    public func gestureName(_ gesture: GestureKind) -> String {
        switch gesture {
        case .magicMouseScrollUp: isJapanese ? "Magic Mouse 上へスクロール" : "Magic Mouse Scroll Up"
        case .magicMouseScrollDown: isJapanese ? "Magic Mouse 下へスクロール" : "Magic Mouse Scroll Down"
        case .trackpadScrollUp: isJapanese ? "トラックパッド 上へスクロール" : "Trackpad Scroll Up"
        case .trackpadScrollDown: isJapanese ? "トラックパッド 下へスクロール" : "Trackpad Scroll Down"
        default: gesture.displayName
        }
    }

    public func ruleCount(_ count: Int) -> String {
        isJapanese ? "\(count) 件" : "\(count) RULES"
    }

    public func conflictMessage(_ conflicts: [String]) -> String {
        let names = conflicts.joined(separator: "\n")
        if isJapanese {
            return "以下のアプリが実行中です。YubiGo! と同時に使用するとカーソル動作が不安定になる可能性があります。\n\n\(names)"
        }
        return "The following apps are running. Using them with YubiGo! may make cursor behavior unstable.\n\n\(names)"
    }
}

@MainActor
func presentAppAlert(_ message: String, strings: AppStrings) {
    let alert = NSAlert()
    alert.messageText = message
    alert.addButton(withTitle: strings.ok)
    alert.runModal()
}
