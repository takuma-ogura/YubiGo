import Cocoa

/// All commands use the running app's state and share its main-actor ordering.
@MainActor public final class AgentCommands {
    typealias Object = [String: Any]
    struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ message: String) { errorDescription = message }
    }

    public nonisolated static let help: [String: String] = [
        "help": "List commands and arguments.",
        "status": "Get bundle ID, Accessibility trust, active app and profile health.",
        "catalog": "List gesture, modifier and shortcut keys and example actions.",
        "settings.get": "Read cursor, scrolling, Dock, login, language and gesture display settings.",
        "settings.set":
            "Patch cursorSpeed (1...15), scrollSpeedV, scrollSpeedH (1...99.99), showInDock, launchAtLogin, language (system|english|japanese), showGestures or gestureColor (orange|yellow|green|blue|purple|pink).",
        "rules.list": "List rules. Optional appBundleID, gesture, enabled.",
        "rules.get": "Read one rule by id (UUID).",
        "rules.add":
            #"Add rule {appName,appBundleID,gesture,action,...}. Example {"rule":{"appName":"Global","appBundleID":"BT.G","gesture":"threeFingerTap","action":{"keyboardShortcut":{"_0":["command","keyC"]}}}}"#,
        "rules.update": "Patch rule by id with changes {field:value,...}. Nested fields are replaced.",
        "rules.delete": "Delete one rule by id.",
        "rules.enable": "Set enabled (boolean) for one id.",
        "rules.copy":
            "Copy one id or all rules selected by fromAppBundleID to targetAppBundleID and targetAppName. Skip input conflicts.",
        "profile.export": "Read the full YubiGo! profile including scrollModifiers.",
        "profile.import":
            "Import profile from profile.export with explicit mode merge (keep existing) or replace (destructive).",
        "btt.preview":
            "Preview BTT database or supplied preset (JSON object/array). Optional overwrite (boolean) for input conflicts.",
        "btt.apply":
            "Import BTT database or supplied preset (JSON object/array). Existing bindings win unless overwrite is true.",
    ]

    let state: AppState

    public init(state: AppState) {
        self.state = state
    }

    public func handle(_ request: Data) -> Data {
        do {
            guard let body = try JSONSerialization.jsonObject(with: request) as? Object,
                let command = body["command"] as? String,
                let arguments = (body["arguments"] ?? Object()) as? Object
            else { throw Failure("Expected {command:string, arguments:object}.") }
            try checkKeys(body, ["command", "arguments"])
            let result = try dispatch(command, arguments)
            return try JSONSerialization.data(withJSONObject: ["ok": true, "result": result])
        } catch {
            let message: String
            switch error {
            case AppStateError.databaseUnavailable:
                message = "Cannot read the BTT database. Check the path and permissions."
            case AppStateError.profileSaveFailed: message = "Could not save profile."
            case AppStateError.staleImport: message = "Profile changed. Preview the BTT import again."
            case AppStateError.unreadableProfile: message = "Stored profile is unreadable."
            case is DecodingError: message = String(describing: error)
            default: message = error.localizedDescription
            }
            let response: Object = ["ok": false, "error": message]
            return (try? JSONSerialization.data(withJSONObject: response))
                ?? Data(#"{"ok":false,"error":"Cannot encode response"}"#.utf8)
        }
    }

    private func dispatch(_ command: String, _ args: Object) throws -> Any {
        guard Self.help[command] != nil else { throw Failure("Unknown command. See help.") }
        switch command {
        case "help", "catalog", "status", "settings.get":
            try checkKeys(args, [])
            if command == "help" { return Self.help }
            if command == "catalog" { return try catalog() }
            if command == "settings.get" { return settings }
            return [
                "bundleID": Bundle.main.bundleIdentifier ?? "",
                "accessibilityTrusted": AXIsProcessTrusted(),
                "frontmostBundleID": NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "",
                "profileLoadFailed": state.profileLoadFailed,
                "ruleCount": state.gestureProfile.rules.count,
                "enabledRuleCount": state.gestureProfile.rules.filter(\.isEnabled).count,
                "scrollModifierCount": state.gestureProfile.scrollModifiers.count,
            ] as Object
        case "settings.set":
            return try setSettings(args)
        default:
            guard !state.profileLoadFailed else {
                throw Failure("Stored profile is unreadable. Repair it in YubiGo! before accessing rules.")
            }
            switch command {
            case "rules.list", "rules.get", "rules.add", "rules.update", "rules.enable", "rules.delete", "rules.copy":
                return try rules(command, args)
            default: return try profiles(command, args)
            }
        }
    }

    private func catalog() throws -> Object {
        let actions: [GestureAction] = [
            .keyboardShortcut([.command, .keyC]),
            .targetedShortcut([.command, .keyT], target: "com.apple.Safari", activate: true),
            .commandLeftClick, .mouseClick(.right), .appSwitcher,
        ]
        return [
            "gestures": GestureKind.allCases.map(\.rawValue),
            "requiredModifiers": ModifierKey.allCases.map(\.rawValue),
            "shortcutKeys": ShortcutKey.allCases.map(\.rawValue),
            "touchDevices": ["trackpad", "magicMouse", "touchBar"],
            "actions": try json(actions),
        ]
    }

    private var settings: Object {
        [
            "cursorSpeed": state.cursorSpeed, "scrollSpeedV": state.scrollSpeedV,
            "scrollSpeedH": state.scrollSpeedH, "showInDock": state.showInDock,
            "language": state.language.rawValue, "launchAtLogin": LoginItemService.isEnabled,
            "showGestures": state.showGestures, "gestureColor": state.gestureColor.rawValue,
        ]
    }

    private func setSettings(_ args: Object) throws -> Object {
        struct Patch: Decodable {
            let cursorSpeed, scrollSpeedV, scrollSpeedH: Double?
            let showInDock, launchAtLogin, showGestures: Bool?
            let language: AppLanguage?
            let gestureColor: FingerGlowColor?
        }
        guard !args.isEmpty, !args.values.contains(where: { $0 is NSNull }) else {
            throw Failure("Provide at least one setting and no null values.")
        }
        try checkKeys(args, Set(settings.keys))
        let patch: Patch = try decode(args)
        for (key, value, maximum) in [
            ("cursorSpeed", patch.cursorSpeed, AppState.maxCursorSpeed),
            ("scrollSpeedV", patch.scrollSpeedV, AppState.maxScrollSpeed),
            ("scrollSpeedH", patch.scrollSpeedH, AppState.maxScrollSpeed),
        ] {
            if let value, !(AppState.minSpeed...maximum).contains(value) {
                throw Failure("\(key) must be between \(AppState.minSpeed) and \(maximum).")
            }
        }
        if let enabled = patch.launchAtLogin, enabled != LoginItemService.isEnabled {
            LoginItemService.setEnabled(enabled)
            guard LoginItemService.isEnabled == enabled else {
                throw Failure("Could not change launchAtLogin. Check System Settings > Login Items.")
            }
        }
        if let value = patch.cursorSpeed { state.cursorSpeed = value }
        if let value = patch.scrollSpeedV { state.scrollSpeedV = value }
        if let value = patch.scrollSpeedH { state.scrollSpeedH = value }
        if let value = patch.showInDock { state.showInDock = value }
        if let value = patch.language { state.language = value }
        if let value = patch.showGestures { state.showGestures = value }
        if let value = patch.gestureColor { state.gestureColor = value }
        state.flushSpeedSettings()
        EventTapService.syncFromState(state)
        return settings
    }

    func checkKeys(_ object: Object, _ keys: Set<String>) throws {
        if let key = object.keys.first(where: { !keys.contains($0) }) { throw Failure("Unknown field: \(key)") }
    }

    func string(_ object: Object, _ key: String) throws -> String {
        guard let value = object[key] as? String, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        else { throw Failure("Expected a nonempty string for \(key).") }
        return value
    }

    func optional<T: Decodable>(_ args: Object, _ key: String) throws -> T? {
        guard let value = args[key] else { return nil }
        return try decode(value) as T
    }

    func decode<T: Decodable>(_ value: Any) throws -> T {
        try JSONDecoder().decode(
            T.self, from: JSONSerialization.data(withJSONObject: value, options: .fragmentsAllowed))
    }

    func json<T: Encodable>(_ value: T) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(value))
    }
}
