import Foundation

struct BTTImportIssue: Codable, Equatable {
    let appBundleID: String
    let triggerType: Int
    let reason: String
    var deviceClass: Int?
    var existing: String?
    var incoming: String?
    var removing: String?
}

struct BTTImportSummary: Codable, Equatable {
    var added = 0
    var retained = 0
    var replaced = 0
    var removed = 0
    var skipped = 0
    var conflicts = 0
    var disabled = 0
    var issues: [BTTImportIssue] = []
}

struct BTTImportSource {
    struct Entry {
        let rule: GestureRule
        let triggerType: Int
        var legacyGesture: GestureKind?
    }

    var entries: [Entry] = []
    var issues: [BTTImportIssue] = []
    var disabled = 0
    var profile: GestureProfile { GestureProfile(rules: entries.map(\.rule)) }
    var skipped: Int { issues.count - disabled }
}

extension GestureRule {
    // Device-less Metal profiles predate Magic Mouse import and represent trackpad inputs.
    var migrationIdentity: ProfileRuleIdentity {
        guard touchDevice == nil else { return profileIdentity }
        var trackpad = self
        trackpad.touchDevice = .trackpad
        return trackpad.profileIdentity
    }

    func conflictsWithInput(of other: GestureRule) -> Bool {
        migrationIdentity == other.migrationIdentity
    }
}

struct BTTImportPlan {
    let profile: GestureProfile
    let summary: BTTImportSummary
    let original: GestureProfile
    let fromDatabase: Bool
    let storedData: Data?
    private let source: BTTImportSource

    func preferringBTT() -> BTTImportPlan {
        BTTImportPlan(
            source: source, original: original, storedData: storedData,
            fromDatabase: fromDatabase, preferBTT: true)
    }

    // Some older profiles mapped 113/114 to down/left swipes. A single matching
    // swipe is ambiguous, so require the complete pair in the same application.
    private static func legacySwipes(
        in profile: GestureProfile, source: BTTImportSource,
        sourceInputs: Set<ProfileRuleIdentity>
    ) -> [ProfileRuleIdentity: GestureRule] {
        let swipes: [Int: GestureKind] = [
            113: .threeFingerSwipeDown, 114: .threeFingerSwipeLeft, 112: .threeFingerSwipeUp,
        ]
        var candidates: [String: [Int: (input: ProfileRuleIdentity, old: GestureRule)]] = [:]
        var seen = Set<ProfileRuleIdentity>()
        for entry in source.entries {
            let incoming = entry.rule
            let input = incoming.migrationIdentity
            guard seen.insert(input).inserted,
                incoming.touchDevice == .trackpad, incoming.requiredModifiers.isEmpty,
                incoming.configuration == nil, let swipe = swipes[entry.triggerType]
            else { continue }
            var old = incoming
            old.gesture = swipe
            old.touchDevice = nil
            guard !sourceInputs.contains(old.migrationIdentity),
                let match = profile.rules.first(where: {
                    $0.isEnabled && $0.configuration == nil && $0.profileIdentity == old.profileIdentity
                        && $0.action == old.action
                })
            else { continue }
            candidates[incoming.appBundleID, default: [:]][entry.triggerType] = (input, match)
        }
        var result: [ProfileRuleIdentity: GestureRule] = [:]
        for group in candidates.values where group[113] != nil && group[114] != nil {
            for candidate in group.values {
                result[candidate.input] = candidate.old
            }
        }
        return result
    }

    init(
        source: BTTImportSource, original: GestureProfile, storedData: Data?,
        fromDatabase: Bool, preferBTT: Bool, repairLegacyTapsOnly: Bool = false
    ) {
        self.source = source
        self.original = original
        self.storedData = storedData
        self.fromDatabase = fromDatabase
        var merged = storedData == nil ? GestureProfile() : original
        var report = BTTImportSummary(
            skipped: source.skipped, disabled: source.disabled, issues: source.issues)
        var seen = Set<ProfileRuleIdentity>()
        // Only unscoped rules matching the old importer's input AND output are candidates.
        // Never remove an old gesture still present as an independent source binding.
        let sourceInputs = Set(source.entries.map { $0.rule.migrationIdentity })
        let swipes = fromDatabase && !repairLegacyTapsOnly
            ? Self.legacySwipes(in: merged, source: source, sourceInputs: sourceInputs) : [:]
        for entry in source.entries {
            var incoming = entry.rule
            func issue(_ reason: String) -> BTTImportIssue {
                BTTImportIssue(
                    appBundleID: incoming.appBundleID,
                    triggerType: entry.triggerType, reason: reason)
            }
            guard seen.insert(incoming.migrationIdentity).inserted else {
                report.issues.append(issue("duplicateInput"))
                report.skipped += 1
                continue
            }
            var previous = swipes[incoming.migrationIdentity]
            if let oldGesture = entry.legacyGesture, oldGesture != incoming.gesture, incoming.requiredModifiers.isEmpty
            {
                var legacy = incoming
                legacy.gesture = oldGesture
                legacy.touchDevice = nil
                legacy.requiredModifiers = []
                if !sourceInputs.contains(legacy.migrationIdentity) {
                    previous = merged.rules.first {
                        $0.configuration == nil && $0.profileIdentity == legacy.profileIdentity
                            && $0.action == legacy.action && $0.isEnabled
                    }
                }
            }
            let index = merged.rules.firstIndex { $0.conflictsWithInput(of: incoming) }
            if repairLegacyTapsOnly {
                // Only move a unique old binding into a vacant slot. Never add, merge or delete rules.
                guard let previous, BTTGestureImporter.isLegacyTapCandidate(previous),
                    incoming.touchDevice == .trackpad, index == nil,
                    source.entries.count(where: { $0.rule.conflictsWithInput(of: incoming) }) == 1,
                    merged.rules.count(where: { $0.conflictsWithInput(of: previous) }) == 1,
                    let slot = merged.rules.firstIndex(of: previous)
                else { continue }
                merged.rules[slot].gesture = incoming.gesture
                merged.rules[slot].touchDevice = .trackpad
                report.replaced += 1
                continue
            }
            let scopesDevice =
                index.map {
                    merged.rules[$0].touchDevice == nil && incoming.touchDevice == .trackpad
                        && merged.rules[$0].action == incoming.action && merged.rules[$0].isEnabled
                } ?? false
            if let index, previous == nil, !scopesDevice,
                merged.rules[index].action == incoming.action, merged.rules[index].isEnabled
            {
                report.retained += 1
                continue
            }
            if previous != nil || index != nil {
                report.conflicts += 1
                let reason = previous != nil ? "legacyMapping" : (scopesDevice ? "deviceScope" : "inputConflict")
                var conflict = issue(reason)
                let current = index.map { merged.rules[$0] } ?? previous
                if index != nil, let previous {
                    conflict.removing = "\(previous.gesture.displayName) · \(previous.action.displayName)"
                }
                conflict.existing = current.map { "\($0.gesture.displayName) · \($0.action.displayName)" }
                conflict.incoming = "\(incoming.gesture.displayName) · \(incoming.action.displayName)"
                report.issues.append(conflict)
                guard preferBTT else {
                    report.retained += 1
                    continue
                }
                if let index {
                    incoming.id = merged.rules[index].id
                    merged.rules[index] = incoming
                    if let previous, let old = merged.rules.firstIndex(where: { $0 == previous }) {
                        merged.rules.remove(at: old)
                        report.removed += 1
                    }
                } else if let previous, let slot = merged.rules.firstIndex(where: { $0.id == previous.id }) {
                    incoming.id = previous.id
                    merged.rules[slot] = incoming
                }
                report.replaced += 1
            } else {
                merged.rules.append(incoming)
                report.added += 1
            }
        }
        profile = report.added + report.replaced > 0 ? merged : original
        summary = report
    }
}
