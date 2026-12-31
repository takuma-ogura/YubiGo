import Foundation
import SQLite3
import Testing
@testable import YubiGoCore

@Suite(.serialized) @MainActor struct AppStateTests {
    init() {
        UserDefaults.standard.removeObject(forKey: AppState.cursorSpeedKey)
        UserDefaults.standard.removeObject(forKey: AppState.scrollSpeedVKey)
        UserDefaults.standard.removeObject(forKey: AppState.scrollSpeedHKey)
        UserDefaults.standard.removeObject(forKey: AppState.gestureProfileKey)
        UserDefaults.standard.removeObject(forKey: AppState.didImportBTTGesturesKey)
        UserDefaults.standard.removeObject(forKey: AppState.bttImporterVersionKey)
        UserDefaults.standard.removeObject(forKey: AppState.legacyTapRepairFlag)
        UserDefaults.standard.removeObject(forKey: AppState.gestureProfileBackupKey)
        for index in 1...3 {
            UserDefaults.standard.removeObject(forKey: "\(AppState.gestureProfileBackupKey).\(index)")
        }
        UserDefaults.standard.removeObject(forKey: AppState.languageKey)
    }

    @Test func displayModeUsesExistingDockPreferenceAcrossLaunches() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        #expect(state.showInDock)
        for visible in [false, true] {
            state.showInDock = visible
            #expect(defaults.object(forKey: "showInDock") as? Bool == visible)
            #expect(AppState(defaults: defaults).showInDock == visible)
        }
    }

    @Test func defaultValues() {
        let state = AppState()
        #expect(state.cursorSpeed == 1.80)
        #expect(state.scrollSpeedV == 1.00)
        #expect(state.scrollSpeedH == 1.00)
        #expect(state.gestureProfile == .defaultBTTProfile)
        #expect(state.language == .system)
    }

    @Test func clampsBelowMinimum() {
        let state = AppState()
        state.cursorSpeed = 0.5
        #expect(state.cursorSpeed == 1.00)
        state.scrollSpeedV = -1.0
        #expect(state.scrollSpeedV == 1.00)
    }

    @Test func clampsAboveMaximum() {
        let state = AppState()
        state.cursorSpeed = 20.0
        #expect(state.cursorSpeed == 15.00)
        state.scrollSpeedH = 150.0
        #expect(state.scrollSpeedH == 99.99)
    }

    @Test func persistsToUserDefaults() async throws {
        let state = AppState()
        state.cursorSpeed = 2.50
        state.scrollSpeedV = 1.50
        state.scrollSpeedH = 2.00

        try await Task.sleep(for: .milliseconds(500))

        let restored = AppState()
        #expect(restored.cursorSpeed == 2.50)
        #expect(restored.scrollSpeedV == 1.50)
        #expect(restored.scrollSpeedH == 2.00)
    }

    @Test func persistsGestureDisplayAndIgnoresUnknownColor() throws {
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        #expect(state.showGestures && state.gestureColor == .orange)
        state.showGestures = false
        state.gestureColor = .purple
        let restored = AppState(defaults: defaults)
        #expect(!restored.showGestures && restored.gestureColor == .purple)
        defaults.set("gold", forKey: AppState.gestureColorKey)
        #expect(AppState(defaults: defaults).gestureColor == .orange)
    }

    @Test func persistsLanguage() {
        let state = AppState()
        state.language = .english

        let restored = AppState()
        #expect(restored.language == .english)
    }

    @Test func reimportsWhenImporterVersionIsOld() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let staleProfile = GestureProfile(rules: [
            GestureRule(appName: "Google Chrome",
                        appBundleID: "com.google.Chrome",
                        gesture: .tipTapRight,
                        action: .keyboardShortcut([.command, .keyT]))
        ])
        UserDefaults.standard.set(try JSONEncoder().encode(staleProfile), forKey: AppState.gestureProfileKey)
        UserDefaults.standard.set(true, forKey: AppState.didImportBTTGesturesKey)
        UserDefaults.standard.set(BTTGestureImporter.currentImporterVersion - 1, forKey: AppState.bttImporterVersionKey)

        let state = AppState(bttDatabaseURL: url)
        state.importBTTGesturesIfNeeded()

        let hasFixedTipTapRight = state.gestureProfile.rules.contains {
            $0.appBundleID == "com.google.Chrome" &&
            $0.gesture == .tipTapRight &&
            $0.action == GestureAction.keyboardShortcut([.control, .tab])
        }
        let hasStaleNewTab = state.gestureProfile.rules.contains {
            $0.gesture == .tipTapRight &&
            $0.action == GestureAction.keyboardShortcut([.command, .keyT])
        }
        let hasTwoFingerTipTapNewTab = state.gestureProfile.rules.contains {
            $0.gesture == .tipTapRightTwoFinger &&
            $0.action == GestureAction.keyboardShortcut([.command, .keyT])
        }

        #expect(!hasFixedTipTapRight)
        #expect(hasStaleNewTab)
        #expect(hasTwoFingerTipTapNewTab)
        #expect(UserDefaults.standard.integer(forKey: AppState.bttImporterVersionKey) == BTTGestureImporter.currentImporterVersion)
    }

    @Test func importsIntoFreshStateWithoutDefaultRules() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let state = AppState(bttDatabaseURL: url)

        state.importBTTGestures()

        #expect(state.gestureProfile.rules.count == 3)
        #expect(!state.gestureProfile.rules.contains { $0.appBundleID == "BT.G" })
    }

    @Test func reportsNewAndRetainedSQLiteRules() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let state = AppState(bttDatabaseURL: url)

        guard case .imported(let first) = state.performBTTImport() else {
            Issue.record("SQLite import should succeed")
            return
        }
        #expect(first.added == 3)

        guard case .imported(let second) = state.performBTTImport() else {
            Issue.record("SQLite reimport should report retained rules")
            return
        }
        #expect(second.added == 0)
        #expect(second.retained == 3)
    }

    @Test func reportsSkippedSQLiteRowsWithoutChangingProfile() throws {
        let url = try makeBTTFixture(gestureEntity: 9, relationGestureColumn: "Z_9APPS_GESTURES")
        try disableSupportedBTTFixtureRows(at: url)
        let state = AppState(bttDatabaseURL: url)
        let before = state.gestureProfile

        #expect(
            state.performBTTImport()
                == .imported(AppStateImportSummary(added: 0, retained: 0, skipped: 1)))
        #expect(state.gestureProfile == before)
        #expect(!state.importBTTGestures())
        #expect(!UserDefaults.standard.bool(forKey: AppState.didImportBTTGesturesKey))
        #expect(UserDefaults.standard.object(forKey: AppState.bttImporterVersionKey) == nil)
    }

    @Test func keepsExistingRulesAndScrollModifiersWhenReimporting() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let local = GestureRule(
            appName: "Google Chrome", appBundleID: "com.google.Chrome",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.command, .keyT]))
        let scroll = ScrollModifierRule(appName: "Global", appBundleID: "BT.G", modifier: .blockVertical)
        UserDefaults.standard.set(
            try JSONEncoder().encode(GestureProfile(rules: [local], scrollModifiers: [scroll])),
            forKey: AppState.gestureProfileKey)
        UserDefaults.standard.set(true, forKey: AppState.didImportBTTGesturesKey)
        UserDefaults.standard.set(BTTGestureImporter.currentImporterVersion - 1, forKey: AppState.bttImporterVersionKey)

        let state = AppState(bttDatabaseURL: url)
        state.importBTTGesturesIfNeeded()

        #expect(state.gestureProfile.rules.count == 3)
        #expect(state.gestureProfile.rules.first?.action == local.action)
        #expect(state.gestureProfile.scrollModifiers == [scroll])
    }

    @Test func doesNotAutoImportOverUndecodableProfile() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        UserDefaults.standard.set(Data("broken".utf8), forKey: AppState.gestureProfileKey)
        UserDefaults.standard.set(false, forKey: AppState.didImportBTTGesturesKey)

        let state = AppState(bttDatabaseURL: url)
        state.importBTTGesturesIfNeeded()

        #expect(UserDefaults.standard.data(forKey: AppState.gestureProfileKey) == Data("broken".utf8))
        #expect(state.gestureProfile == .defaultBTTProfile)
    }

    @Test func backsUpUndecodableProfileBeforeFirstEdit() throws {
        let broken = Data("broken".utf8)
        UserDefaults.standard.set(broken, forKey: AppState.gestureProfileKey)
        let state = AppState()
        let replacement = GestureProfile(rules: [])

        state.gestureProfile = replacement

        #expect(UserDefaults.standard.data(forKey: AppState.gestureProfileBackupKey) == broken)
        #expect(state.gestureProfile == replacement)
    }

    @Test func keepsExistingBackupBeforeFirstEdit() {
        let previousBackup = Data("previous".utf8)
        UserDefaults.standard.set(Data("broken".utf8), forKey: AppState.gestureProfileKey)
        UserDefaults.standard.set(previousBackup, forKey: AppState.gestureProfileBackupKey)
        let state = AppState()

        state.gestureProfile = GestureProfile(rules: [])

        #expect(UserDefaults.standard.data(forKey: AppState.gestureProfileBackupKey) == previousBackup)
        #expect(UserDefaults.standard.data(forKey: "\(AppState.gestureProfileBackupKey).1") == Data("broken".utf8))
    }

    @Test func keepsPreviousProfileWhenNewProfileCannotBeEncoded() {
        let state = AppState()
        let previous = state.gestureProfile
        let invalid = GestureProfile(rules: [
            GestureRule(
                appName: "Safari",
                appBundleID: "com.apple.Safari",
                gesture: .tipTapRight,
                action: .keyboardShortcut([.command, .keyT]),
                configuration: GestureConfiguration(longTouchDuration: .nan))
        ])

        #expect(!state.updateGestureProfile(invalid))
        #expect(!state.updateGestureProfile(invalid))
        #expect(state.gestureProfile == previous)
        #expect(UserDefaults.standard.data(forKey: AppState.gestureProfileKey) == nil)
        #expect(UserDefaults.standard.data(forKey: "\(AppState.gestureProfileBackupKey).1") == nil)

        let replacement = GestureProfile(rules: [])
        #expect(state.updateGestureProfile(replacement))
        #expect(AppState().gestureProfile == replacement)
    }

    @Test func doesNotDuplicateBrokenBackupWhenOlderSlotAlreadyMatches() {
        let broken = Data("broken".utf8)
        UserDefaults.standard.set(broken, forKey: AppState.gestureProfileKey)
        UserDefaults.standard.set(Data("other".utf8), forKey: AppState.gestureProfileBackupKey)
        UserDefaults.standard.set(broken, forKey: "\(AppState.gestureProfileBackupKey).1")
        let state = AppState()
        let invalid = GestureProfile(rules: [
            GestureRule(
                appName: "Safari",
                appBundleID: "com.apple.Safari",
                gesture: .tipTapRight,
                action: .keyboardShortcut([.command, .keyT]),
                configuration: GestureConfiguration(longTouchDuration: .nan))
        ])

        #expect(!state.updateGestureProfile(invalid))
        #expect(!state.updateGestureProfile(invalid))
        #expect(UserDefaults.standard.data(forKey: "\(AppState.gestureProfileBackupKey).1") == broken)
        #expect(UserDefaults.standard.data(forKey: "\(AppState.gestureProfileBackupKey).2") == nil)
    }

    @Test func failedImportDoesNotMarkBTTVersion() throws {
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        let state = AppState(
            bttDatabaseURL: url,
            profileSaver: { _ in throw NSError(domain: "MetalTests", code: 1) })

        #expect(state.performBTTImport() == .saveFailed)
        #expect(UserDefaults.standard.bool(forKey: AppState.didImportBTTGesturesKey) == false)
        #expect(UserDefaults.standard.object(forKey: AppState.bttImporterVersionKey) == nil)
    }

    @Test func summarizesAddedRetainedAndSkippedPresetRules() throws {
        let state = AppState()
        let data = mixedTouchPresetJSON()

        let first = try state.importBTTGesturesSummary(fromJSON: data)
        #expect(first == AppStateImportSummary(added: 1, retained: 0, skipped: 2))

        let second = try state.importBTTGesturesSummary(fromJSON: data)
        #expect(second == AppStateImportSummary(added: 0, retained: 1, skipped: 2))
    }

    @Test func importsOnlyNewShortcutRulesFromJSON() throws {
        let state = AppState()
        let data = touchPresetJSON()

        let added = try state.importBTTGestures(fromJSON: data)

        #expect(added == 1)
        #expect(
            state.gestureProfile.rules.contains {
                $0.appBundleID == "com.apple.Safari" && $0.gesture == .tipTapRight
                    && $0.action == .keyboardShortcut([.control, .tab])
            })
        #expect(try state.importBTTGestures(fromJSON: data) == 0)
    }

    @Test func malformedJSONLeavesProfileUnchanged() {
        let state = AppState()
        let before = state.gestureProfile

        do {
            _ = try state.importBTTGestures(fromJSON: Data("not json".utf8))
            Issue.record("Malformed JSON should throw")
        } catch {
            #expect(state.gestureProfile == before)
        }
    }

    @Test func keepsEditedRuleAndReloadsItAfterPresetImport() throws {
        let edited = GestureRule(
            appName: "Safari",
            appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.command, .keyT]),
            touchDevice: .trackpad)
        let state = AppState()
        state.gestureProfile = GestureProfile(rules: [edited])
        let data = touchPresetJSON()

        #expect(try state.importBTTGestures(fromJSON: data) == 0)
        #expect(state.gestureProfile.rules == [edited])
        #expect(AppState().gestureProfile.rules == [edited])
    }

    @Test func keepsLegacyTrackpadOverrideAndImportsMagicMouseSeparately() throws {
        let edited = GestureRule(
            appName: "Safari",
            appBundleID: "com.apple.Safari",
            gesture: .tipTapRight,
            action: .keyboardShortcut([.command, .keyT]))
        UserDefaults.standard.set(
            try JSONEncoder().encode(GestureProfile(rules: [edited])),
            forKey: AppState.gestureProfileKey)
        let state = AppState()

        #expect(try state.importBTTGestures(fromJSON: touchPresetJSON()) == 0)
        #expect(state.gestureProfile.rules == [edited])
        #expect(AppState().gestureProfile.rules == [edited])

        let added = try state.importBTTGestures(
            fromJSON: touchPresetJSON(triggerClass: "BTTTriggerTypeMagicMouse", triggerType: 17))
        #expect(added == 1)
        #expect(state.gestureProfile.rules.contains { $0.touchDevice == .magicMouse })
    }
}

private func touchPresetJSON(
    triggerClass: String = "BTTTriggerTypeTouchpadAll",
    triggerType: Int = 114
) -> Data {
    Data(
        """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Safari",
            "BTTAppBundleIdentifier": "com.apple.Safari",
            "BTTTriggers": [{
              "BTTTriggerClass": "\(triggerClass)",
              "BTTTriggerType": \(triggerType),
              "BTTEnabled": 1,
              "BTTActionsToExecute": [{
                "BTTPredefinedActionType": 264,
                "BTTShortcutToSend": "59,48"
              }]
            }]
          }]
        }
        """.utf8)
}

private func mixedTouchPresetJSON() -> Data {
    Data(
        """
        {
          "BTTPresetContent": [{
            "BTTAppName": "Safari",
            "BTTAppBundleIdentifier": "com.apple.Safari",
            "BTTTriggers": [
              {
                "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                "BTTTriggerType": 114,
                "BTTEnabled": 1,
                "BTTActionsToExecute": [{
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "59,48"
                }]
              },
              {
                "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                "BTTTriggerType": 114,
                "BTTEnabled": 0,
                "BTTActionsToExecute": [{
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "59,48"
                }]
              },
              {
                "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                "BTTTriggerType": 999,
                "BTTEnabled": 1,
                "BTTActionsToExecute": [{
                  "BTTPredefinedActionType": 264,
                  "BTTShortcutToSend": "59,48"
                }]
              }
            ]
          }]
        }
        """.utf8)
}

private func disableSupportedBTTFixtureRows(at url: URL) throws {
    var database: OpaquePointer?
    guard sqlite3_open(url.path, &database) == SQLITE_OK, let database else {
        throw FixtureError.openFailed
    }
    defer { sqlite3_close(database) }
    let sql = "UPDATE ZBTTBASEENTITY SET ZISENABLED = 0 WHERE ZGESTURETYPE IN (113, 114, 133);"
    guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else {
        throw FixtureError.execFailed
    }
}

private enum FixtureError: Error {
    case openFailed
    case execFailed
}
