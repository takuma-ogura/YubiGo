import Foundation
import SQLite3
import Testing

@testable import YubiGoCore

@Suite struct BTTMigrationTests {
    @Test @MainActor func startupRepairsOnlyVerifiedLegacyTapsOnce() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase(extraSQL: """
            INSERT INTO ZBTTBASEENTITY (Z_PK,Z_ENT,ZNAME,ZBUNDLEIDENTIFIER) VALUES (5,2,'Global','BT.G');
            INSERT INTO ZBTTBASEENTITY (Z_PK,Z_ENT,ZGESTURETYPE,ZISTOUCHPAD,ZISENABLED,ZACTION,ZSHORTCUT,ZBELONGSTOPRESET2)
            VALUES (61,8,100,1,1,-1,'59,56,123',43), (62,8,101,1,1,-1,'59,56,124',43),
                   (63,8,102,1,1,-1,'59,56,126',43), (64,8,103,1,1,-1,'59,56,125',43),
                   (65,8,104,1,1,-1,'58,36',43), (66,8,105,1,1,-1,'55,12',43);
            INSERT INTO Z_2APPS_GESTURES SELECT 5,Z_PK FROM ZBTTBASEENTITY WHERE Z_PK >= 61 OR Z_PK = 56;
            """)
        defer { try? FileManager.default.removeItem(at: url) }
        let mappings: [(GestureKind, GestureKind, [ShortcutKey])] = [
            (.oneFingerTapLeftSide, .threeFingerSwipeLeft, [.control, .shift, .leftArrow]),
            (.oneFingerTapRightSide, .threeFingerSwipeRight, [.control, .shift, .rightArrow]),
            (.oneFingerTapBottom, .threeFingerSwipeUp, [.control, .shift, .upArrow]),
            (.oneFingerTapTop, .threeFingerSwipeDown, [.control, .shift, .downArrow]),
            (.oneFingerTapLeftSideMiddle, .threeFingerTap, [.option, .return]),
            (.oneFingerTapUpperRight, .fourFingerSwipeDown, [.command, .keyQ]),
        ]
        var rules = mappings.map {
            GestureRule(appName: "Global", appBundleID: "BT.G", gesture: $0.0, action: .keyboardShortcut($0.2))
        }
        let chrome = GestureRule(appName: "Custom name", appBundleID: "com.google.Chrome",
                                 gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        rules.append(chrome)
        rules.append(GestureRule(appName: "Other", appBundleID: "org.test.other",
                                 gesture: chrome.gesture, action: chrome.action))
        rules.append(GestureRule(appName: "Global", appBundleID: "BT.G",
                                 gesture: .oneFingerTapRightSideMiddle, action: chrome.action))
        let original = GestureProfile(rules: rules, scrollModifiers: [
            ScrollModifierRule(appName: "Global", appBundleID: "BT.G", modifier: .blockVertical)
        ])
        var expected = original
        for (index, gesture) in (mappings.map { $0.1 } + [.fourFingerSwipeDown]).enumerated() {
            expected.rules[index].gesture = gesture
            expected.rules[index].touchDevice = .trackpad
        }
        let store = GestureProfileStore(defaults: defaults)
        try store.save(original)
        store.markBTTImported()
        let before = defaults.data(forKey: AppState.gestureProfileKey)
        let missing = url.appendingPathExtension("missing")
        AppState(bttDatabaseURL: missing, defaults: defaults).importBTTGesturesIfNeeded()
        #expect(defaults.data(forKey: AppState.gestureProfileKey) == before)
        #expect(!defaults.bool(forKey: AppState.legacyTapRepairFlag))
        let failed = AppState(bttDatabaseURL: url, defaults: defaults) { _ in
            #expect(defaults.data(forKey: AppState.gestureProfileBackupKey) == before)
            throw CocoaError(.fileWriteUnknown)
        }
        failed.importBTTGesturesIfNeeded()
        #expect(failed.gestureProfile == original)
        #expect(!defaults.bool(forKey: AppState.legacyTapRepairFlag))
        #expect(defaults.data(forKey: AppState.gestureProfileKey) == before)
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        state.importBTTGesturesIfNeeded()
        #expect(state.gestureProfile.rules.map(\.gesture) == expected.rules.map(\.gesture))
        #expect(try store.load() == expected)
        #expect(defaults.data(forKey: AppState.gestureProfileBackupKey) == before)
        // A deliberate later edit back to the old input must survive a restart.
        try store.save(original)
        AppState(bttDatabaseURL: url, defaults: defaults).importBTTGesturesIfNeeded()
        #expect(try store.load() == original)
    }

    @Test(arguments: [true, false]) @MainActor
    func startupRepairPreservesPendingImport(previouslyImported: Bool) throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let store = GestureProfileStore(defaults: defaults)
        let old = GestureRule(appName: "Chrome", appBundleID: "com.google.Chrome",
                              gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        let original = GestureProfile(rules: [old])
        try store.save(original)
        if previouslyImported { store.markBTTImported(version: BTTGestureImporter.currentImporterVersion - 1) }
        var attempts = 0
        let failed = AppState(bttDatabaseURL: url, defaults: defaults) { _ in
            attempts += 1
            throw CocoaError(.fileWriteUnknown)
        }
        failed.importBTTGesturesIfNeeded()
        #expect(attempts == 1)
        #expect(try store.load() == original)
        #expect(store.bttImporterVersion < BTTGestureImporter.currentImporterVersion)
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        state.importBTTGesturesIfNeeded()
        #expect(state.gestureProfile.rules.first { $0.id == old.id }?.gesture == .fourFingerSwipeDown)
        #expect(state.gestureProfile.rules.contains { $0.gesture == .tipTapLeft })
        #expect(store.bttImporterVersion == BTTGestureImporter.currentImporterVersion)
    }

    @Test @MainActor func startupProtectsAmbiguousAndEditedLegacyTaps() throws {
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let old = GestureRule(appName: "Chrome", appBundleID: "com.google.Chrome",
                              gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        var disabled = old, edited = old, scoped = old, modified = old, configured = old, destination = old
        disabled.isEnabled = false
        edited.action = .keyboardShortcut([.command, .keyW])
        scoped.touchDevice = .trackpad
        modified.requiredModifiers = [.shift]
        configured.configuration = GestureConfiguration(longTouchDuration: 0.6)
        destination.id = UUID()
        destination.gesture = .fourFingerSwipeDown
        destination.action = edited.action
        var duplicate = old
        duplicate.id = UUID()
        for rules in [[disabled], [edited], [scoped], [modified], [configured], [old, destination], [old, duplicate]] {
            let suite = "MetalMigrationTests.\(UUID().uuidString)"
            let defaults = try #require(UserDefaults(suiteName: suite))
            defer { defaults.removePersistentDomain(forName: suite) }
            let store = GestureProfileStore(defaults: defaults)
            let original = GestureProfile(rules: rules)
            try store.save(original)
            store.markBTTImported()
            AppState(bttDatabaseURL: url, defaults: defaults).importBTTGesturesIfNeeded()
            #expect(try store.load() == original)
            #expect(defaults.data(forKey: AppState.gestureProfileBackupKey) == nil)
        }
    }

    @Test(arguments: [107, 123]) @MainActor
    func startupSkipsDuplicateSourceAndIndependentTap(trigger: Int) throws {
        let url = try migrationDatabase(extraSQL: """
            INSERT INTO ZBTTBASEENTITY (Z_PK,Z_ENT,ZGESTURETYPE,ZISTOUCHPAD,ZISENABLED,ZACTION,ZSHORTCUT,ZBELONGSTOPRESET2)
            VALUES (61,8,\(trigger),1,1,-1,'55,13',43);
            INSERT INTO Z_2APPS_GESTURES VALUES (4,61);
            """)
        defer { try? FileManager.default.removeItem(at: url) }
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = GestureProfileStore(defaults: defaults)
        let original = GestureProfile(rules: [
            GestureRule(appName: "Chrome", appBundleID: "com.google.Chrome",
                        gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        ])
        try store.save(original)
        store.markBTTImported()
        AppState(bttDatabaseURL: url, defaults: defaults).importBTTGesturesIfNeeded()
        #expect(try store.load() == original)
        #expect(defaults.data(forKey: AppState.gestureProfileBackupKey) == nil)
    }

    @Test func localizedPreviewShowsCountsAndConflicts() {
        let issue = BTTImportIssue(
            appBundleID: "org.test.WezTerm", triggerType: 113,
            reason: "legacyMapping", existing: "Swipe", incoming: "TipTap")
        let jp = AppStrings(language: .japanese)
        let en = AppStrings(language: .english)
        #expect(jp.bttReport(.init(added: 12)).contains("追加 12件"))
        #expect(en.bttReport(.init(added: 12)).contains("Added 12"))
        #expect(jp.bttIssue(issue).contains("旧バージョン"))
        #expect(en.bttIssue(issue).contains("Swipe → TipTap"))
    }

    @Test func databaseUsesNativeIDsAndKeepsDevicesSeparate() throws {
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let result = BTTGestureImporter.databaseImport(from: url)
        let rules = result.profile.rules
        #expect(rules.count == 10)
        #expect(result.skipped == 4)
        #expect(rules.filter { $0.gesture == .tipTapRight }.count == 2)
        #expect(rules.allSatisfy { $0.touchDevice != nil })
        #expect(
            rules.contains {
                $0.touchDevice == .magicMouse && $0.gesture == .tipTapRight
                    && $0.action == .keyboardShortcut([.option, .command, .rightArrow])
            })
        #expect(rules.contains { $0.gesture == .oneFingerTap && $0.action == .mouseClick(.left) })
        #expect(rules.contains { $0.gesture == .twoFingerTap && $0.action == .mouseClick(.right) })
        #expect(rules.contains { $0.gesture == .threeFingerClick && $0.action == .commandLeftClick })
        #expect(rules.contains { $0.gesture == .threeFingerSwipeLeft && $0.requiredModifiers == [.command] })
        #expect(rules.contains { $0.gesture == .fourFingerSwipeDown && $0.requiredModifiers.isEmpty })
        #expect(
            rules.contains {
                $0.gesture == .cornerClickBottomRight
                    && $0.action
                        == .targetedShortcut(
                            [.command, .keyN], target: "/System/Library/CoreServices/Finder.app", activate: true)
            })
    }

    @Test @MainActor func previewsProtectsAndReplacesOnlyMatchingInputs() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        let edited = GestureRule(
            appName: "WezTerm", appBundleID: "org.test.WezTerm",
            gesture: .tipTapRight, action: .keyboardShortcut([.command, .keyT]))
        var helium = edited
        helium.id = UUID()
        helium.appBundleID = "org.test.Helium"
        let original = GestureProfile(rules: [edited, helium])
        state.gestureProfile = original
        let preset = Data(
            """
            [{"BTTAppName":"WezTerm","BTTAppBundleIdentifier":"org.test.WezTerm","BTTTriggers":[
              {"BTTTriggerType":114,"BTTTriggerClass":"BTTTriggerTypeTouchpadAll","BTTPredefinedActionType":264,"BTTShortcutToSend":"59,48"},
              {"BTTTriggerType":17,"BTTTriggerClass":"BTTTriggerTypeMagicMouse","BTTPredefinedActionType":2},
              {"BTTTriggerType":4,"BTTTriggerClass":"BTTTriggerTypeMagicMouse","BTTPredefinedActionType":4},
              {"BTTTriggerType":16,"BTTTriggerClass":"BTTTriggerTypeMagicMouse","BTTPredefinedActionType":3,"BTTRequiredModifierKeys":1}
            ]}]
            """.utf8)
        let preview = try state.previewBTTImport(fromJSON: preset)
        #expect(preview.summary.conflicts == 1)
        #expect(preview.summary.added == 2)
        #expect(preview.summary.skipped == 1)
        #expect(state.gestureProfile == original)
        try state.applyBTTImport(preview)
        #expect(state.gestureProfile.rules.first == edited)
        #expect(state.gestureProfile.rules.count == 4)
        let replace = try state.previewBTTImport(fromJSON: preset, preferBTT: true)
        #expect(replace.summary.replaced == 1)
        try state.applyBTTImport(replace)
        let restored = AppState(defaults: defaults)
        #expect(restored.gestureProfile.rules.first?.id == edited.id)
        #expect(restored.gestureProfile.rules.first?.action == .keyboardShortcut([.control, .tab]))
        #expect(restored.gestureProfile.rules.contains(helium))
        #expect(restored.gestureProfile.rules.count == 4)
        #expect(try restored.previewBTTImport(fromJSON: preset).summary.conflicts == 0)
    }

    @Test @MainActor func rejectsStalePreview() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        let plan = try state.previewBTTImport()
        state.gestureProfile = GestureProfile()
        #expect(throws: AppStateError.self) { try state.applyBTTImport(plan) }
        #expect(state.gestureProfile.rules.isEmpty)
        #expect(!defaults.bool(forKey: AppState.didImportBTTGesturesKey))
    }

    @Test @MainActor func removesOnlyUneditedLegacyMappingsAfterExplicitReplacement() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        let legacy = GestureRule(
            appName: "Google Chrome", appBundleID: "com.google.Chrome",
            gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        let customized = GestureRule(
            appName: "Google Chrome", appBundleID: "com.google.Chrome",
            gesture: .oneFingerTapLeftSide, action: .keyboardShortcut([.command, .keyH]))
        state.gestureProfile = GestureProfile(rules: [legacy, customized])
        let safe = try state.previewBTTImport()
        #expect(safe.profile.rules.contains(legacy))
        #expect(safe.summary.conflicts == 1)
        try state.applyBTTImport(safe)
        let replace = try state.previewBTTImport(preferBTT: true)
        try state.applyBTTImport(replace)
        #expect(state.gestureProfile.rules.contains(customized))
        #expect(!state.gestureProfile.rules.contains(legacy))
        #expect(state.gestureProfile.rules.filter { $0.gesture == .fourFingerSwipeDown }.count == 1)
        #expect(try state.previewBTTImport().summary.conflicts == 0)
        #expect(defaults.data(forKey: AppState.gestureProfileBackupKey) != nil)
    }

    @Test @MainActor func replacementRepairsPairedLegacySwipesAndScopesUnchangedActions() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        func legacy(_ gesture: GestureKind, _ action: GestureAction) -> GestureRule {
            GestureRule(
                appName: "Google Chrome", appBundleID: "com.google.Chrome",
                gesture: gesture, action: action)
        }
        let left = legacy(.threeFingerSwipeLeft, .keyboardShortcut([.control, .tab]))
        let down = legacy(.threeFingerSwipeDown, .keyboardShortcut([.control, .shift, .tab]))
        let up = legacy(.threeFingerSwipeUp, .commandLeftClick)
        let same = legacy(.tipTapRightTwoFinger, .keyboardShortcut([.command, .keyT]))
        state.gestureProfile = GestureProfile(rules: [left, down, up, same])
        let preview = try state.previewBTTImport()
        #expect(preview.summary.issues.filter { $0.reason == "legacyMapping" }.count == 3)
        #expect(preview.profile.rules.starts(with: [left, down, up, same]))
        try state.applyBTTImport(preview)
        let replacement = try state.previewBTTImport(preferBTT: true)
        try state.applyBTTImport(replacement)
        let result = state.gestureProfile
        #expect(result.rules.count == 10)
        #expect(result.rules.first(where: { $0.id == same.id })?.touchDevice == .trackpad)
        #expect(result.rules.first(where: { $0.id == left.id })?.gesture == .tipTapRight)
        #expect(result.rules.first(where: { $0.id == down.id })?.gesture == .tipTapLeft)
        #expect(result.rules.first(where: { $0.id == up.id })?.gesture == .threeFingerClick)
        #expect(
            result.matchingRule(
                for: .tipTapRightTwoFinger, frontmostBundleID: same.appBundleID,
                device: .magicMouse) == nil)
        #expect(try state.previewBTTImport(preferBTT: true).summary.replaced == 0)
        state.gestureProfile = GestureProfile(rules: [down, up])
        let partial = try state.previewBTTImport(preferBTT: true)
        #expect(partial.profile.rules.starts(with: [down, up]))
    }

    @Test(arguments: [true, false])
    @MainActor func legacySwipesOnlyReplaceUnmodifiedInputs(modifiedFirst: Bool) throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
        defer { try? FileManager.default.removeItem(at: url) }
        var database: OpaquePointer?
        guard sqlite3_open(url.path, &database) == SQLITE_OK, let database else {
            throw CocoaError(.fileReadUnknown)
        }
        defer { sqlite3_close(database) }
        let pk = modifiedFirst ? 16 : 18
        let sql = """
            ALTER TABLE ZBTTBASEENTITY ADD COLUMN ZMODIFIERKEYS INTEGER DEFAULT -1;
            UPDATE ZBTTBASEENTITY SET ZISENABLED = 0 WHERE ZGESTURETYPE NOT IN (113, 114);
            INSERT INTO ZBTTBASEENTITY
                (Z_PK,Z_ENT,ZGESTURETYPE,ZISTOUCHPAD,ZISENABLED,ZACTION,ZSHORTCUT,ZBELONGSTOPRESET2,ZMODIFIERKEYS)
            VALUES (\(pk),8,114,1,1,-1,'59,48',43,1048576);
            INSERT INTO Z_2APPS_GESTURES VALUES (4,\(pk));
            """
        guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        let left = GestureRule(
            appName: "Google Chrome", appBundleID: "com.google.Chrome",
            gesture: .threeFingerSwipeLeft, action: .keyboardShortcut([.control, .tab]))
        let down = GestureRule(
            appName: left.appName, appBundleID: left.appBundleID,
            gesture: .threeFingerSwipeDown, action: .keyboardShortcut([.control, .shift, .tab]))
        state.gestureProfile = GestureProfile(rules: [left, down])
        let plan = try state.previewBTTImport(preferBTT: true)
        #expect(plan.summary.added == 1)
        #expect(plan.summary.replaced == 2)
        try state.applyBTTImport(plan)
        let rules = state.gestureProfile.rules
        #expect(Set(rules.map(\.id)).count == 3)
        #expect(rules.contains { $0.id == down.id && $0.gesture == .tipTapLeft && $0.requiredModifiers.isEmpty })
        #expect(rules.contains { $0.id == left.id && $0.gesture == .tipTapRight && $0.requiredModifiers.isEmpty })
        #expect(rules.contains { $0.id != left.id && $0.gesture == .tipTapRight && $0.requiredModifiers == [.command] })
        let again = try state.previewBTTImport(preferBTT: true)
        #expect(again.summary.retained == 3)
        #expect(again.profile == state.gestureProfile)
    }

    @Test @MainActor func reportsEditedDestinationAndLegacyRemoval() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = try migrationDatabase()
        defer { try? FileManager.default.removeItem(at: url) }
        let state = AppState(bttDatabaseURL: url, defaults: defaults)
        let legacy = GestureRule(
            appName: "Google Chrome", appBundleID: "com.google.Chrome",
            gesture: .oneFingerTapUpperRight, action: .keyboardShortcut([.command, .keyQ]))
        let edited = GestureRule(
            appName: legacy.appName, appBundleID: legacy.appBundleID,
            gesture: .fourFingerSwipeDown, action: .keyboardShortcut([.command, .keyW]))
        let original = GestureProfile(rules: [legacy, edited])
        state.gestureProfile = original
        let preview = try state.previewBTTImport()
        let issue = try #require(preview.summary.issues.first { $0.triggerType == 107 })
        #expect(issue.removing?.contains(legacy.gesture.displayName) == true)
        #expect(issue.existing?.contains(edited.action.displayName) == true)
        #expect(issue.incoming?.contains(legacy.action.displayName) == true)
        #expect(preview.profile.rules.starts(with: original.rules))
        #expect(preview.summary.removed == 0)
        let plan = preview.preferringBTT()
        #expect(plan.summary.removed == 1)
        try state.applyBTTImport(plan)
        let backup = try #require(defaults.data(forKey: AppState.gestureProfileBackupKey))
        #expect(try JSONDecoder().decode(GestureProfile.self, from: backup) == original)
        #expect(!state.gestureProfile.rules.contains(legacy))
        #expect(state.gestureProfile.rules.first { $0.id == edited.id }?.action == legacy.action)
        let repeatPlan = try state.previewBTTImport(preferBTT: true)
        #expect(repeatPlan.profile == state.gestureProfile)
        #expect(repeatPlan.summary.removed == 0)
    }

    @Test @MainActor func notifiesOnceAfterSuccessfulChangeOnly() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        let original = GestureProfile(rules: [
            GestureRule(appName: "Chrome", appBundleID: "com.google.Chrome",
                        gesture: .tipTapRight, action: .keyboardShortcut([.control, .tab])),
        ])
        state.gestureProfile = original
        var changes: [GestureProfile] = []
        state.onGestureProfileChange = { previous in
            changes.append(previous)
            #expect(state.gestureProfile.rules.isEmpty)
        }
        defer { state.onGestureProfileChange = nil }
        state.gestureProfile = original
        var invalid = original
        invalid.rules[0].configuration = GestureConfiguration(longTouchDuration: .nan)
        #expect(!state.updateGestureProfile(invalid))
        state.gestureProfile = GestureProfile()
        state.gestureProfile = GestureProfile()
        #expect(changes == [original])
    }

    @Test @MainActor func refusesUnreadableProfileAndMissingDatabase() throws {
        let suite = "MetalMigrationTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let fresh = AppState(bttDatabaseURL: url, defaults: defaults)
        #expect(throws: AppStateError.self) { try fresh.previewBTTImport() }
        #expect(!FileManager.default.fileExists(atPath: url.path))
        let broken = Data("broken".utf8)
        defaults.set(broken, forKey: AppState.gestureProfileKey)
        let state = AppState(defaults: defaults)
        #expect(throws: AppStateError.self) { try state.previewBTTImport(fromJSON: Data("[]".utf8), preferBTT: true) }
        #expect(defaults.data(forKey: AppState.gestureProfileKey) == broken)
    }
}

private func migrationDatabase(extraSQL: String = "") throws -> URL {
    let url = try makeBTTFixture(gestureEntity: 8, relationGestureColumn: "Z_8APPS_GESTURES")
    var database: OpaquePointer?
    guard sqlite3_open(url.path, &database) == SQLITE_OK, let database else {
        throw CocoaError(.fileReadUnknown)
    }
    defer { sqlite3_close(database) }
    let sql = """
        ALTER TABLE ZBTTBASEENTITY ADD COLUMN ZMODIFIERKEYS INTEGER DEFAULT -1;
        INSERT INTO ZBTTBASEENTITY
            (Z_PK,Z_ENT,ZGESTURETYPE,ZISTOUCHPAD,ZISENABLED,ZACTION,ZSHORTCUT,ZBELONGSTOPRESET2,ZMODIFIERKEYS)
        VALUES (51,8,17,0,1,-1,'58,55,124',43,-1),
               (52,8,1,0,1,3,'',43,-1),
               (53,8,4,0,1,4,'',43,-1),
               (54,8,112,1,1,2,'',43,-1),
               (55,8,100,1,1,-1,'59,56,123',43,1048576),
               (56,8,107,1,1,-1,'55,12',43,-1),
               (57,8,158,1,1,10,'',43,-1),
               (58,8,-1,1,1,-1,'',43,-1),
               (59,8,-1,7,1,-1,'',43,-1),
               (60,8,17,7,1,-1,'55,12',43,-1);
        INSERT INTO Z_2APPS_GESTURES SELECT 4,Z_PK FROM ZBTTBASEENTITY WHERE Z_PK >= 51;
        \(extraSQL)
        """
    guard sqlite3_exec(database, sql, nil, nil, nil) == SQLITE_OK else { throw CocoaError(.fileWriteUnknown) }
    return url
}
