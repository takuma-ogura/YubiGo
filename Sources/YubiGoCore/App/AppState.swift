import Cocoa

@Observable @MainActor
public final class AppState {
    public static let minSpeed: Double = 1.00
    public static let maxCursorSpeed: Double = 15.00
    public static let maxScrollSpeed: Double = 99.99

    static let cursorSpeedKey = "cursorSpeed"
    static let scrollSpeedVKey = "scrollSpeedV"
    static let scrollSpeedHKey = "scrollSpeedH"
    static let showInDockKey = "showInDock"
    static let gestureProfileKey = "gestureProfile.v1"
    static let didImportBTTGesturesKey = "didImportBTTGestures.v1"
    static let bttImporterVersionKey = "bttImporterVersion.v1"
    static let legacyTapRepairFlag = "repairedLegacyBTTTaps.v1"
    static let gestureProfileBackupKey = "gestureProfile.backup.v1"
    static let showGesturesKey = "showGestures"
    static let gestureColorKey = "gestureColor"
    static let languageKey = "language.v1"

    public var cursorSpeed: Double {
        get { _cursorSpeed }
        set {
            _cursorSpeed = Self.clamped(newValue, max: Self.maxCursorSpeed)
            debounceSave(Self.cursorSpeedKey, value: _cursorSpeed)
        }
    }

    public var scrollSpeedV: Double {
        get { _scrollSpeedV }
        set {
            _scrollSpeedV = Self.clamped(newValue, max: Self.maxScrollSpeed)
            debounceSave(Self.scrollSpeedVKey, value: _scrollSpeedV)
        }
    }

    public var scrollSpeedH: Double {
        get { _scrollSpeedH }
        set {
            _scrollSpeedH = Self.clamped(newValue, max: Self.maxScrollSpeed)
            debounceSave(Self.scrollSpeedHKey, value: _scrollSpeedH)
        }
    }

    public var showInDock: Bool {
        get { _showInDock }
        set {
            _showInDock = newValue
            defaults.set(newValue, forKey: Self.showInDockKey)
            applyDockVisibility(newValue)
        }
    }

    public var language: AppLanguage {
        get { _language }
        set {
            _language = newValue
            defaults.set(newValue.rawValue, forKey: Self.languageKey)
        }
    }

    /// ジェスチャーが反応したとき、使った指をカーソルのそばで光らせる
    public var showGestures: Bool {
        get { _showGestures }
        set {
            _showGestures = newValue
            defaults.set(newValue, forKey: Self.showGesturesKey)
            FingerGlow.shared.isEnabled = newValue
        }
    }

    public var gestureColor: FingerGlowColor {
        get { _gestureColor }
        set {
            _gestureColor = newValue
            defaults.set(newValue.rawValue, forKey: Self.gestureColorKey)
            FingerGlow.shared.color = newValue
        }
    }

    public var gestureProfile: GestureProfile {
        get { _gestureProfile }
        set { _ = updateGestureProfile(newValue) }
    }

    private var _cursorSpeed: Double = 1.80
    private var _scrollSpeedV: Double = 1.00
    private var _scrollSpeedH: Double = 1.00
    private var _showInDock: Bool = true
    private var _language: AppLanguage = .system
    private var _showGestures = true
    private var _gestureColor = FingerGlowColor.orange
    private var _gestureProfile: GestureProfile = .defaultBTTProfile
    private var hasStoredGestureProfile = false
    private(set) var profileLoadFailed = false
    @ObservationIgnored public var onGestureProfileChange: ((GestureProfile) -> Void)?
    private var saveTimers: [String: Timer] = [:]
    private let defaults: UserDefaults
    private let gestureStore: GestureProfileStore
    private let bttDatabaseURL: URL
    private let profileSaver: ((GestureProfile) throws -> Void)?

    public convenience init(bttDatabaseURL: URL = BTTGestureImporter.defaultDatabaseURL,
                            defaults: UserDefaults = .standard) {
        self.init(bttDatabaseURL: bttDatabaseURL, defaults: defaults, profileSaver: nil)
    }

    init(bttDatabaseURL: URL = BTTGestureImporter.defaultDatabaseURL,
         defaults: UserDefaults = .standard, profileSaver: ((GestureProfile) throws -> Void)?) {
        self.bttDatabaseURL = bttDatabaseURL
        self.defaults = defaults
        self.profileSaver = profileSaver
        self.gestureStore = GestureProfileStore(
            profileKey: Self.gestureProfileKey, importedKey: Self.didImportBTTGesturesKey,
            importerVersionKey: Self.bttImporterVersionKey, defaults: defaults)
        if let v = defaults.object(forKey: Self.cursorSpeedKey) as? Double {
            _cursorSpeed = Self.clamped(v, max: Self.maxCursorSpeed)
        }
        if let v = defaults.object(forKey: Self.scrollSpeedVKey) as? Double {
            _scrollSpeedV = Self.clamped(v, max: Self.maxScrollSpeed)
        }
        if let v = defaults.object(forKey: Self.scrollSpeedHKey) as? Double {
            _scrollSpeedH = Self.clamped(v, max: Self.maxScrollSpeed)
        }
        if let v = defaults.object(forKey: Self.showInDockKey) as? Bool {
            _showInDock = v
        }
        if let v = defaults.string(forKey: Self.languageKey), let language = AppLanguage(rawValue: v) {
            _language = language
        }
        if let v = defaults.object(forKey: Self.showGesturesKey) as? Bool {
            _showGestures = v
        }
        if let v = defaults.string(forKey: Self.gestureColorKey), let color = FingerGlowColor(rawValue: v) {
            _gestureColor = color
        }
        FingerGlow.shared.isEnabled = _showGestures
        FingerGlow.shared.color = _gestureColor
        hasStoredGestureProfile = defaults.data(forKey: Self.gestureProfileKey) != nil
        do {
            _gestureProfile = try gestureStore.load()
        } catch {
            profileLoadFailed = hasStoredGestureProfile
            _gestureProfile = .defaultBTTProfile
            EventTapService.log("Gesture profile load failed; preserving stored data")
        }
        MultitouchGestureService.updateProfile(_gestureProfile)
    }

    public func importBTTGesturesIfNeeded() {
        guard !profileLoadFailed else {
            EventTapService.log("BTT import skipped; stored gesture profile is unreadable")
            return
        }
        do {
            try repairLegacyTapsIfNeeded()
        } catch {
            EventTapService.log("Legacy BTT tap repair deferred; preserving stored profile")
            return
        }
        guard
            !hasStoredGestureProfile || !gestureStore.didImportBTT
                || gestureStore.bttImporterVersion < BTTGestureImporter.currentImporterVersion
        else { return }
        _ = performBTTImport()
    }

    private func repairLegacyTapsIfNeeded() throws {
        guard !defaults.bool(forKey: Self.legacyTapRepairFlag) else { return }
        if hasStoredGestureProfile, gestureProfile.rules.contains(where: BTTGestureImporter.isLegacyTapCandidate) {
            let source = try BTTGestureImporter.databaseSource(from: bttDatabaseURL)
            guard !source.entries.isEmpty else { throw AppStateError.databaseUnavailable }
            guard let data = defaults.data(forKey: Self.gestureProfileKey),
                  try JSONDecoder().decode(GestureProfile.self, from: data) == gestureProfile
            else { throw AppStateError.staleImport }
            let plan = BTTImportPlan(source: source, original: gestureProfile, storedData: data,
                                     fromDatabase: true, preferBTT: false, repairLegacyTapsOnly: true)
            try saveBTTProfileChanges(plan)
        }
        defaults.set(true, forKey: Self.legacyTapRepairFlag)
    }

    @discardableResult
    public func importBTTGestures() -> Bool {
        guard case .imported(let summary) = performBTTImport() else { return false }
        return summary.added > 0
    }

    func previewBTTImport(fromJSON data: Data? = nil, preferBTT: Bool = false) throws -> BTTImportPlan {
        guard !profileLoadFailed else { throw AppStateError.unreadableProfile }
        let source: BTTImportSource
        if let data {
            source = try BTTGestureImporter.presetImport(fromJSON: data)
        } else {
            source = try BTTGestureImporter.databaseSource(from: bttDatabaseURL)
        }
        return BTTImportPlan(source: source, original: gestureProfile,
                             storedData: defaults.data(forKey: Self.gestureProfileKey),
                             fromDatabase: data == nil, preferBTT: preferBTT)
    }

    private func saveBTTProfileChanges(_ plan: BTTImportPlan) throws {
        guard !profileLoadFailed, plan.original == gestureProfile,
              defaults.data(forKey: Self.gestureProfileKey) == plan.storedData
        else { throw AppStateError.staleImport }
        let summary = plan.summary
        if summary.added + summary.replaced > 0 {
            if let data = plan.storedData { backupProfile(data) }
            guard updateGestureProfile(plan.profile) else { throw AppStateError.profileSaveFailed }
        }
    }

    func applyBTTImport(_ plan: BTTImportPlan) throws {
        try saveBTTProfileChanges(plan)
        let summary = plan.summary
        if plan.fromDatabase, summary.added + summary.replaced + summary.retained > 0 {
            gestureStore.markBTTImported(version: BTTGestureImporter.currentImporterVersion)
        }
    }

    func performBTTImport() -> AppStateImportResult {
        do {
            let plan = try previewBTTImport()
            try applyBTTImport(plan)
            let summary = plan.summary
            guard summary.added + summary.retained + summary.skipped > 0 else { return .noSupportedRules }
            return .imported(AppStateImportSummary(added: summary.added, retained: summary.retained, skipped: summary.skipped))
        } catch AppStateError.databaseUnavailable {
            return .noSupportedRules
        } catch {
            return .saveFailed
        }
    }

    func importBTTGestures(fromJSON data: Data) throws -> Int {
        try importBTTGesturesSummary(fromJSON: data).added
    }

    func importBTTGesturesSummary(fromJSON data: Data) throws -> AppStateImportSummary {
        let plan = try previewBTTImport(fromJSON: data)
        try applyBTTImport(plan)
        let summary = plan.summary
        return AppStateImportSummary(added: summary.added, retained: summary.retained, skipped: summary.skipped + summary.disabled)
    }

    @discardableResult
    func updateGestureProfile(_ profile: GestureProfile) -> Bool {
        if profileLoadFailed, let data = defaults.data(forKey: Self.gestureProfileKey) { backupProfile(data) }
        do {
            if let profileSaver {
                try profileSaver(profile)
            } else {
                try gestureStore.save(profile)
            }
        } catch {
            EventTapService.log("Gesture profile save failed")
            return false
        }
        let previous = _gestureProfile
        _gestureProfile = profile
        hasStoredGestureProfile = true
        profileLoadFailed = false
        MultitouchGestureService.updateProfile(profile)
        if previous != profile { onGestureProfileChange?(previous) }
        return true
    }

    public func applyDockVisibility(_ show: Bool) {
        NSApp?.setActivationPolicy(show ? .regular : .accessory)
    }

    private func debounceSave(_ key: String, value: Double) {
        saveTimers[key]?.invalidate()
        saveTimers[key] = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [self] _ in
            MainActor.assumeIsolated { defaults.set(value, forKey: key) }
        }
    }

    func flushSpeedSettings() {
        for timer in saveTimers.values where timer.isValid { timer.fire() }
        saveTimers.removeAll()
    }

    private func backupProfile(_ data: Data) {
        guard let existing = defaults.data(forKey: Self.gestureProfileBackupKey) else {
            defaults.set(data, forKey: Self.gestureProfileBackupKey)
            return
        }
        guard existing != data else { return }
        var index = 1
        while let backup = defaults.data(forKey: "\(Self.gestureProfileBackupKey).\(index)") {
            if backup == data { return }
            index += 1
        }
        defaults.set(data, forKey: "\(Self.gestureProfileBackupKey).\(index)")
    }

    private static func clamped(_ value: Double, max upper: Double) -> Double {
        min(max(value, minSpeed), upper)
    }
}

struct AppStateImportSummary: Equatable {
    let added: Int
    let retained: Int
    let skipped: Int
}

enum AppStateImportResult: Equatable {
    case imported(AppStateImportSummary)
    case noSupportedRules
    case saveFailed
}

enum AppStateError: Error {
    case profileSaveFailed
    case unreadableProfile
    case staleImport
    case databaseUnavailable
}
