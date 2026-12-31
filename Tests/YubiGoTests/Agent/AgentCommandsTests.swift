import Foundation
import Testing

@testable import YubiGoCore

@Suite(.serialized) @MainActor struct AgentCommandsTests {
    typealias Object = [String: Any]

    private func send(_ engine: AgentCommands, _ name: String, _ arguments: Object = [:], ok: Bool = true) throws
        -> Object
    {
        let request = try JSONSerialization.data(withJSONObject: ["command": name, "arguments": arguments])
        let response = try #require(JSONSerialization.jsonObject(with: engine.handle(request)) as? Object)
        #expect(response["ok"] as? Bool == ok, "\(name): \(response["error"] ?? "")")
        if !ok { #expect(response["error"] is String) }
        return response
    }

    @Test func rejectsMalformedCommandsAndInvalidPartialSettings() throws {
        let suite = "AgentCommandsTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let oldSpeeds = (currentCursorExtra, currentScrollSpeedV, currentScrollSpeedH)
        defer { (currentCursorExtra, currentScrollSpeedV, currentScrollSpeedH) = oldSpeeds }
        let state = AppState(defaults: defaults)
        let engine = AgentCommands(state: state)
        _ = try send(engine, "status")
        _ = try send(engine, "bad.command", ok: false)
        _ = try send(engine, "settings.set", ["cursorSpeed": 4, "scrollSpeedV": 100], ok: false)
        _ = try send(engine, "settings.set", ["cursorSpeed": true], ok: false)
        #expect(state.cursorSpeed == 1.8)
        _ = try send(engine, "settings.set", ["cursorSpeed": 3, "language": "english", "showInDock": false])
        #expect(state.cursorSpeed == 3)
        #expect(currentCursorExtra == 2)
        #expect(state.language == .english)
        #expect(!state.showInDock)
        state.showInDock = true
        let settings = try send(engine, "settings.get")["result"] as? Object
        #expect(settings?["showInDock"] as? Bool == true)
        #expect(defaults.double(forKey: AppState.cursorSpeedKey) == 3)
        _ = try send(engine, "settings.set", ["showGestures": false, "gestureColor": "gold"], ok: false)
        #expect(state.showGestures)
        let display = try #require(send(engine, "settings.set", ["showGestures": false, "gestureColor": "blue"])["result"] as? Object)
        #expect(display["showGestures"] as? Bool == false)
        #expect(display["gestureColor"] as? String == "blue")
    }
    private func withProfile(_ body: (AppState, UserDefaults) throws -> Void) throws {
        let suite = "AgentCommandsTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let state = AppState(defaults: defaults)
        state.gestureProfile = GestureProfile()
        try body(state, defaults)
    }

    private var example: Object {
        [
            "appName": "Example", "appBundleID": "org.example", "gesture": "tipTapRight",
            "action": ["keyboardShortcut": ["_0": ["command", "keyT"]]],
        ]
    }

    @Test func editCopyDisableAndDelete() throws {
        try withProfile { state, defaults in
            let engine = AgentCommands(state: state)
            let added = try #require(send(engine, "rules.add", ["rule": example])["result"] as? Object)
            let id = try #require(added["id"] as? String)
            _ = try send(engine, "rules.add", ["rule": example], ok: false)
            _ = try send(engine, "rules.update", ["id": id, "changes": ["gesture": "tipTapLeft"]])
            _ = try send(engine, "rules.update", ["id": id, "changes": ["enabled": false]], ok: false)
            _ = try send(engine, "rules.update", ["id": id, "changes": ["isEnabled": NSNull()]], ok: false)
            let copy: Object = ["id": id, "targetAppBundleID": "org.other", "targetAppName": "Other"]
            _ = try send(engine, "rules.copy", copy)
            _ = try send(engine, "rules.copy", copy)
            #expect(state.gestureProfile.rules.count == 2)
            _ = try send(engine, "rules.enable", ["id": id, "enabled": false])
            let list = try #require(send(engine, "rules.list", ["enabled": false])["result"] as? [Object])
            #expect(list.count == 1)
            _ = try send(engine, "rules.delete", ["id": id])
            _ = try send(engine, "rules.get", ["id": id], ok: false)
            let remaining = AppState(defaults: defaults).gestureProfile.rules
            #expect(remaining.count == 1)
            #expect(remaining.first?.gesture == .tipTapLeft)
            #expect(remaining.first?.appBundleID == "org.other")
            #expect(remaining.first?.id.uuidString != id)
        }
    }

    @Test func importRoundTripMergeAndCorruptionProtection() throws {
        try withProfile { state, defaults in
            let engine = AgentCommands(state: state)
            _ = try send(engine, "rules.add", ["rule": example])
            state.gestureProfile.scrollModifiers = [
                .init(appName: "Global", appBundleID: "BT.G", modifier: .swapAxes)
            ]
            let before = state.gestureProfile
            let profile = try #require(send(engine, "profile.export")["result"] as? Object)
            _ = try send(engine, "profile.import", ["profile": profile, "mode": "merge"])
            #expect(state.gestureProfile == before)
            _ = try send(engine, "profile.import", ["profile": ["rules": []], "mode": "replace"], ok: false)
            #expect(state.gestureProfile == before)
            state.gestureProfile = GestureProfile()
            _ = try send(engine, "profile.import", ["profile": profile, "mode": "replace"])
            #expect(state.gestureProfile == before)
            let bad = Data("broken".utf8)
            defaults.set(bad, forKey: AppState.gestureProfileKey)
            let unreadable = AgentCommands(state: AppState(defaults: defaults))
            _ = try send(unreadable, "status")
            _ = try send(unreadable, "profile.export", ok: false)
            _ = try send(unreadable, "profile.import", ["profile": profile, "mode": "replace"], ok: false)
            #expect(defaults.data(forKey: AppState.gestureProfileKey) == bad)
        }
    }

    @Test func protectsScriptsAndReportsSaveFailure() throws {
        try withProfile { state, defaults in
            let engine = AgentCommands(state: state)
            var script = example
            script["gesture"] = "scriptOutputChanged"
            let trigger: Object = [
                "kind": "scriptOutputChanged", "checkInterval": 10, "triggerForInitialValue": false, "script": "1",
            ]
            script["configuration"] = ["scriptConditionTrigger": trigger]
            _ = try send(engine, "rules.add", ["rule": script], ok: false)
            #expect(state.gestureProfile.rules.isEmpty)
            let failing = AppState(defaults: defaults, profileSaver: { _ in throw AppStateError.profileSaveFailed })
            _ = try send(AgentCommands(state: failing), "rules.add", ["rule": example], ok: false)
            #expect(failing.gestureProfile.rules.isEmpty)
        }
    }

    @Test func previewAndExplicitBTTOverwrite() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            _ = try send(engine, "rules.add", ["rule": example])
            let trigger: Object = [
                "BTTTriggerType": 114, "BTTTriggerClass": "BTTTriggerTypeTouchpadAll",
                "BTTPredefinedActionType": 264, "BTTShortcutToSend": "59,48",
            ]
            let preset: [Object] = [
                ["BTTAppName": "Example", "BTTAppBundleIdentifier": "org.example", "BTTTriggers": [trigger]]
            ]
            let before = state.gestureProfile
            _ = try send(engine, "btt.preview", ["preset": preset, "overwrite": true])
            #expect(state.gestureProfile == before)
            _ = try send(engine, "btt.apply", ["preset": preset])
            #expect(state.gestureProfile == before)
            _ = try send(engine, "btt.apply", ["preset": preset, "overwrite": true])
            #expect(state.gestureProfile.rules.first?.action == .keyboardShortcut([.control, .tab]))
        }
    }

    @Test func finderTarget() {
        let finder = RunningTargetApplication(
            processIdentifier: 42, bundleIdentifier: "com.apple.finder",
            bundlePath: "/System/Library/CoreServices/Finder.app")
        #expect(
            GestureActionExecutor.resolveTargetApplication(
                target: "/System/Library/CoreServices/Finder.app",
                applications: [finder]) == finder)
    }

    @Test func profileAndIndividualWritesEnforceSameScrollConstraints() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            var invalid = example
            invalid["id"] = UUID().uuidString
            invalid["gesture"] = "trackpadScrollUp"
            for key in ["missingModifier", "wrongDevice"] {
                if key == "wrongDevice" {
                    invalid["requiredModifiers"] = ["shift"]
                    invalid["touchDevice"] = "magicMouse"
                }
                let profile: Object = ["rules": [invalid], "scrollModifiers": []]
                _ = try send(engine, "rules.add", ["rule": invalid], ok: false)
                _ = try send(engine, "profile.import", ["profile": profile, "mode": "replace"], ok: false)
                _ = try send(engine, "profile.import", ["profile": profile, "mode": "merge"], ok: false)
            }
            #expect(state.gestureProfile.rules.isEmpty)
        }
    }

    @Test func rejectsUnrepresentableScrollModifiers() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            let modifier: Object = [
                "appName": "Global", "appBundleID": "BT.G", "requiredModifiers": [],
                "isEnabled": true, "modifier": ["speed": ["horizontal": 1e100, "vertical": 1]],
            ]
            let profile: Object = ["rules": [], "scrollModifiers": [modifier]]
            _ = try send(engine, "profile.import", ["profile": profile, "mode": "replace"], ok: false)
            #expect(state.gestureProfile.scrollModifiers.isEmpty)
        }
    }

    @Test func rejectsMismatchedOrEmptyTriggerConditions() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            let cases: [(String, Object)] = [
                ("tipTapRight", ["dateTimeTrigger": Object()]),
                ("tipTapLeft", ["dateTimeTrigger": ["repeatInterval": 30]]),
                ("dateTimeBased", ["dateTimeTrigger": Object()]),
                (
                    "keyboardShortcutTrigger",
                    ["keyboardShortcutTrigger": ["keys": [], "triggerOnDown": true] as Object]
                ),
                ("keySequence", ["keySequenceTrigger": ["keys": [], "deleteTypedCharacters": 0] as Object]),
                ("appDidLaunch", [:]),
                ("appDidLaunch", ["applicationEventTrigger": ["kind": "appDidTerminate"]]),
                ("appDidLaunch", ["applicationEventTrigger": ["kind": "appDidLaunch"], "dateTimeTrigger": Object()]),
            ]
            var baseline = example
            baseline["gesture"] = "threeFingerSwipeLeft"
            _ = try send(engine, "rules.add", ["rule": baseline])
            let initial = state.gestureProfile
            let id = try #require(initial.rules.first?.id.uuidString)
            for (gesture, configuration) in cases {
                let changes: Object = ["gesture": gesture, "configuration": configuration]
                var bad = example.merging(changes) { _, new in new }
                bad["id"] = UUID().uuidString
                let profile: Object = ["rules": [bad], "scrollModifiers": []]
                _ = try send(engine, "rules.add", ["rule": bad], ok: false)
                _ = try send(engine, "rules.update", ["id": id, "changes": changes], ok: false)
                _ = try send(engine, "profile.import", ["profile": profile, "mode": "replace"], ok: false)
                #expect(state.gestureProfile == initial)
                if state.gestureProfile != initial { state.gestureProfile = initial }
            }
            _ = try send(
                engine, "rules.update",
                [
                    "id": id,
                    "changes": [
                        "gesture": "dateTimeBased", "configuration": ["dateTimeTrigger": ["repeatInterval": 60]],
                    ] as Object,
                ])
            #expect(state.gestureProfile.rules.first?.configuration?.dateTimeTrigger?.repeatInterval == 60)
            let keys: Object = ["keys": ["command", "keyF"], "triggerOnDown": true]
            _ = try send(
                engine, "rules.update",
                [
                    "id": id,
                    "changes": [
                        "gesture": "keyboardShortcutTrigger", "configuration": ["keyboardShortcutTrigger": keys],
                    ] as Object,
                ])
            #expect(
                state.gestureProfile.rules.first?.configuration?.keyboardShortcutTrigger?.keys == [.command, .keyF])
        }
    }

    @Test func canResolveLegacyConflictsWithoutCreatingDuplicates() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            let first = GestureRule(appName: "App", appBundleID: "app", gesture: .tipTapLeft, action: .appSwitcher)
            var second = first
            second.id = UUID()
            let id = second.id.uuidString
            state.gestureProfile = GestureProfile(rules: [first, second])
            _ = try send(engine, "rules.enable", ["id": id, "enabled": false])
            #expect(state.gestureProfile.rules.last?.isEnabled == false)
            _ = try send(engine, "rules.enable", ["id": id, "enabled": true], ok: false)
            _ = try send(engine, "rules.update", ["id": id, "changes": ["gesture": "tipTapRight"]])
            _ = try send(engine, "rules.enable", ["id": id, "enabled": true])
            #expect(state.gestureProfile.rules.first == first)
        }
    }

    @Test func cannotOptIntoScriptsOrTriggerActionsThroughConfiguration() throws {
        try withProfile { state, _ in
            let engine = AgentCommands(state: state)
            let script = GestureRule(
                appName: "App", appBundleID: "app", gesture: .scriptOutputChanged,
                action: .appSwitcher,
                configuration: .init(
                    scriptConditionTrigger: .init(
                        kind: .scriptOutputChanged, script: "1", checkInterval: 10, triggerForInitialValue: false)))
            let encoded = try JSONSerialization.jsonObject(with: JSONEncoder().encode(script))
            _ = try send(engine, "rules.add", ["rule": encoded, "allowScripts": true], ok: false)
            state.gestureProfile = GestureProfile(rules: [script])
            _ = try send(engine, "rules.enable", ["id": script.id.uuidString, "enabled": false])
            _ = try send(engine, "rules.enable", ["id": script.id.uuidString, "enabled": true], ok: false)
            for command in ["rules.run", "ai.trigger", "named.trigger"] {
                #expect(AgentCommands.help[command] == nil)
                _ = try send(engine, command, ok: false)
            }
        }
    }

    @Test func invalidClickCountsDoNotGenerateSteps() {
        for count in [Int.min, -1, 0, 101, Int.max] {
            for phase: MouseClickPhase in [.click, .down, .up] {
                let action = GestureAction.mouseClick(.left, clickCount: count, modifiers: [.command], phase: phase)
                #expect(GestureActionExecutor.plan(for: action).isEmpty)
            }
        }
        #expect(GestureActionExecutor.plan(for: .mouseClick(.right, clickCount: 100)).count == 200)
    }
}
