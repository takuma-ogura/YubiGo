import Foundation

extension AgentCommands {
    func index(_ args: Object) throws -> Int {
        guard let id = UUID(uuidString: try string(args, "id")),
            let index = state.gestureProfile.rules.firstIndex(where: { $0.id == id })
        else {
            throw Failure("Unknown rule id.")
        }
        return index
    }

    func rules(_ command: String, _ args: Object) throws -> Any {
        var profile = state.gestureProfile
        switch command {
        case "rules.list":
            try checkKeys(args, ["appBundleID", "gesture", "enabled"])
            let bundle: String? = try optional(args, "appBundleID")
            let gesture: GestureKind? = try optional(args, "gesture")
            let enabled: Bool? = try optional(args, "enabled")
            return try json(
                profile.rules.filter {
                    (bundle == nil || bundle == $0.appBundleID) && (gesture == nil || gesture == $0.gesture)
                        && (enabled == nil || enabled == $0.isEnabled)
                })
        case "rules.get":
            try checkKeys(args, ["id"])
            return try json(profile.rules[index(args)])
        case "rules.delete":
            try checkKeys(args, ["id"])
            let removed = profile.rules.remove(at: try index(args))
            try save(profile)
            return try json(removed)
        case "rules.copy":
            try checkKeys(args, ["id", "fromAppBundleID", "targetAppName", "targetAppBundleID"])
            let target = try string(args, "targetAppBundleID")
            let name = try string(args, "targetAppName")
            guard (args["id"] == nil) != (args["fromAppBundleID"] == nil) else {
                throw Failure("Specify either id or fromAppBundleID.")
            }
            let originals: [GestureRule]
            if args["id"] != nil {
                originals = [profile.rules[try index(args)]]
            } else {
                let source = try string(args, "fromAppBundleID")
                originals = profile.rules.filter { $0.appBundleID == source }
            }
            guard !originals.isEmpty else { throw Failure("No source rules.") }
            let copies = originals.map { rule in
                var rule = rule
                rule.id = UUID()
                rule.appName = name
                rule.appBundleID = target
                return rule
            }
            return try merge(GestureProfile(rules: try copies.map { try normalized($0) }))
        default:
            break
        }

        let rule: GestureRule
        let position: Int?
        if command == "rules.add" {
            try checkKeys(args, ["rule"])
            guard var fields = args["rule"] as? Object else { throw Failure("Expected rule object.") }
            if fields["id"] == nil { fields["id"] = UUID().uuidString }
            rule = try decodeRule(fields)
            position = nil
        } else {
            let offset = try index(args)
            let existing = profile.rules[offset]
            if command == "rules.enable" {
                try checkKeys(args, ["id", "enabled"])
                guard let enabled: Bool = try optional(args, "enabled") else { throw Failure("Missing enabled.") }
                var updated = existing
                updated.isEnabled = enabled
                rule = enabled ? try normalized(updated) : updated
            } else {
                try checkKeys(args, ["id", "changes"])
                guard let changes = args["changes"] as? Object, !changes.isEmpty, changes["id"] == nil,
                    var fields = try json(existing) as? Object
                else { throw Failure("Expected changes without id.") }
                if let gesture = changes["gesture"] as? String, gesture != existing.gesture.rawValue {
                    fields.removeValue(forKey: "configuration")
                    fields.removeValue(forKey: "touchDevice")
                }
                fields.merge(changes) { _, replacement in replacement }
                rule = try decodeRule(fields)
            }
            position = offset
        }
        // Legacy profiles may already contain duplicate inputs. They must remain editable to disable a conflict.
        let disablingDuplicate =
            position.map { !rule.isEnabled && profile.rules[$0].conflictsWithInput(of: rule) } ?? false
        if let conflict = profile.rules.enumerated().first(where: {
            $0.offset != position
                && ($0.element.id == rule.id || (!disablingDuplicate && $0.element.conflictsWithInput(of: rule)))
        }) {
            throw Failure("Conflicting rule: \(conflict.element.id)")
        }
        if let position { profile.rules[position] = rule } else { profile.rules.append(rule) }
        try save(profile)
        return try json(rule)
    }

    private func decodeRule(_ fields: Object) throws -> GestureRule {
        var fields = fields
        for field in ["configuration", "touchDevice"] where fields[field] is NSNull {
            fields.removeValue(forKey: field)
        }
        return try normalized(strictDecode(fields))
    }

    private func normalized(_ input: GestureRule) throws -> GestureRule {
        var rule = input
        guard BTTGestureImporter.matchesConfiguration(rule.configuration, for: rule.gesture) else {
            throw Failure("Invalid or mismatched configuration for \(rule.gesture.rawValue).")
        }
        guard !GestureRuleEditor.requiresModifier(for: rule.gesture, modifiers: rule.requiredModifiers) else {
            throw Failure("Trackpad and Magic Mouse scroll gestures require a modifier.")
        }
        if let device = GestureRuleEditor.touchDevice(for: rule.gesture) {
            guard rule.touchDevice == nil || rule.touchDevice == device else { throw Failure("Wrong scroll device.") }
            rule.touchDevice = device
        }
        return rule
    }

    func profiles(_ command: String, _ args: Object) throws -> Any {
        switch command {
        case "profile.export":
            try checkKeys(args, [])
            return try json(state.gestureProfile)
        case "profile.import":
            try checkKeys(args, ["profile", "mode"])
            guard let object = args["profile"] as? Object else { throw Failure("Expected profile object.") }
            var profile: GestureProfile = try strictDecode(object)
            profile.rules = try profile.rules.map { try normalized($0) }
            try validate(profile)
            switch try string(args, "mode") {
            case "merge": return try merge(profile)
            case "replace":
                guard object["scrollModifiers"] != nil else { throw Failure("Replace requires scrollModifiers.") }
                try save(profile)
                return ["ruleCount": profile.rules.count, "scrollModifierCount": profile.scrollModifiers.count]
            default: throw Failure("Expected mode merge or replace.")
            }
        case "btt.preview", "btt.apply":
            try checkKeys(args, ["preset", "overwrite"])
            let data = try args["preset"].map { value -> Data in
                guard value is Object || value is [Any] else { throw Failure("Expected a BTT JSON object or array.") }
                return try JSONSerialization.data(withJSONObject: value)
            }
            let overwrite: Bool = try optional(args, "overwrite") ?? false
            let plan = try state.previewBTTImport(fromJSON: data, preferBTT: overwrite)
            if command == "btt.apply" {
                try validate(plan.profile)
                try checkScripts(plan.profile)
                try state.applyBTTImport(plan)
            }
            return try json(plan.summary)
        default:
            throw Failure("Unknown profile command.")
        }
    }

    private func merge(_ incoming: GestureProfile) throws -> Object {
        var result = state.gestureProfile
        let original = result.rules.count
        var ids = Set(result.rules.map(\.id))
        var inputs = Set(result.rules.map(\.migrationIdentity))
        for rule in incoming.rules where !ids.contains(rule.id) && inputs.insert(rule.migrationIdentity).inserted {
            ids.insert(rule.id)
            result.rules.append(rule)
        }
        let scrollCount = result.scrollModifiers.count
        var modifiers = Set(result.scrollModifiers)
        result.scrollModifiers.append(contentsOf: incoming.scrollModifiers.filter { modifiers.insert($0).inserted })
        let added = result.rules.count - original
        let addedScroll = result.scrollModifiers.count - scrollCount
        if added > 0 || addedScroll > 0 { try save(result) }
        return [
            "added": added, "skipped": incoming.rules.count - added, "addedScrollModifiers": addedScroll,
            "ids": result.rules.dropFirst(original).map { $0.id.uuidString },
        ]
    }

    private func save(_ profile: GestureProfile) throws {
        try validate(profile)
        try checkScripts(profile)
        guard state.updateGestureProfile(profile) else { throw Failure("Could not save profile.") }
    }

    private func checkScripts(_ profile: GestureProfile) throws {
        let existing = Set(state.gestureProfile.rules)
        for rule in profile.rules where rule.isEnabled && !existing.contains(rule) {
            if rule.configuration?.scriptConditionTrigger?.script != nil
                || rule.configuration?.genericDeviceTrigger?.analyzerScript != nil
            {
                throw Failure("The CLI cannot enable new or modified scripts.")
            }
        }
    }

    private func validate(_ profile: GestureProfile) throws {
        guard Set(profile.rules.map(\.id)).count == profile.rules.count else { throw Failure("Duplicate rule id.") }
        for rule in profile.rules {
            try validateApp(rule.appName, rule.appBundleID)
            try validate(rule.action)
        }
        for item in profile.scrollModifiers {
            try validateApp(item.appName, item.appBundleID)
            let values: [Double] =
                switch item.modifier {
                case .speed(let x, let y), .acceleration(let x, let y), .deadZone(let x, let y),
                    .clamp(let x, let y), .fixedTick(let x, let y):
                    [x, y]
                case .dominantAxis(let x), .debounce(let x): [x]
                case .reverse, .blockHorizontal, .blockVertical, .swapAxes: []
                }
            guard values.allSatisfy({ EventTapService.discreteScrollDelta($0) != nil }) else {
                throw Failure("Scroll modifier value is out of range.")
            }
        }
    }

    private func validateApp(_ name: String, _ bundle: String) throws {
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            !bundle.isEmpty, !bundle.contains(where: \.isWhitespace)
        else {
            throw Failure("Expected appName and appBundleID. Use BT.G for global rules.")
        }
    }

    func validate(_ action: GestureAction) throws {
        switch action {
        case .keyboardShortcut(let keys), .targetedShortcut(let keys, _, _):
            guard !keys.isEmpty else { throw Failure("Empty keyboard shortcut.") }
            if case .targetedShortcut(_, let target, _) = action,
                target.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            {
                throw Failure("Empty target.")
            }
        case .mouseClick(_, let count, let modifiers, _):
            guard GestureActionExecutor.validClickCounts.contains(count),
                modifiers.allSatisfy({ $0.modifierEventFlag != nil })
            else {
                throw Failure("Expected 1...100 clicks and modifier keys only.")
            }
        case .appSwitcher, .commandLeftClick: break
        }
    }

    // Codable ignores extra fields and supplies legacy defaults. Avoid silent data loss on agent writes.
    private func strictDecode<T: Codable>(_ object: Object) throws -> T {
        let value: T = try decode(object)
        try checkFields(object, against: json(value), path: "")
        return value
    }

    private func checkFields(_ input: Any, against output: Any, path: String) throws {
        if let input = input as? Object, let output = output as? Object {
            for (key, value) in input {
                guard let encoded = output[key], !(value is NSNull) else {
                    throw Failure("Unknown or null field: \(path)\(key)")
                }
                try checkFields(value, against: encoded, path: "\(path)\(key).")
            }
        } else if let input = input as? [Any], let output = output as? [Any] {
            guard input.count == output.count else { throw Failure("Duplicate values in \(path)") }
            for (a, b) in zip(input, output) { try checkFields(a, against: b, path: path) }
        }
    }
}
