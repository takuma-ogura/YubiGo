import Foundation
import AppKit
import SQLite3

struct BTTGestureRow {
    var appName: String
    var appBundleID: String
    var gestureType: Int
    var isTrackpad: Bool
    var isEnabled: Bool
    var action: Int
    var shortcut: String
    var deviceClass: Int?
    var modifiers = 0
    var hasAdditionalActions = false
}

private struct BTTJSONPreset: Decodable {
    var content: [BTTJSONApp]

    enum CodingKeys: String, CodingKey {
        case content = "BTTPresetContent"
    }
}

private struct BTTJSONApp: Decodable {
    var appName: String?
    var appBundleID: String?
    var triggers: [BTTJSONTrigger]

    enum CodingKeys: String, CodingKey {
        case appName = "BTTAppName"
        case appBundleID = "BTTAppBundleIdentifier"
        case triggers = "BTTTriggers"
    }
}

private struct BTTJSONTrigger: Decodable {
    var uuid: String?
    var triggerType: Int
    var triggerClass: String
    var triggerName: String?
    var touchBarButtonName: String?
    var streamDeckButtonName: String?
    var description: String?
    var descriptionReadOnly: String?
    var gestureConfig: String?
    var triggerConfig: BTTJSONTriggerConfig?
    var additionalConfiguration: String?
    var requiredModifierKeys: Int?
    var enabled: Int?
    var actions: [BTTJSONAction]?
    var additionalActions: [BTTJSONAction]?
    var longPressActions: [BTTJSONAction]?
    var touchReleaseActions: [BTTJSONAction]?
    var pressDownActions: [BTTJSONAction]?
    var firstScrollActions: [BTTJSONAction]?
    var genericDeviceName: String?
    var genericDeviceConfiguration: LosslessStringDictionary?
    var dragDownActions: [BTTJSONAction]?
    var dragUpActions: [BTTJSONAction]?
    var dragLeftActions: [BTTJSONAction]?
    var dragRightActions: [BTTJSONAction]?
    var dragDownContinuousActions: [BTTJSONAction]?
    var dragUpContinuousActions: [BTTJSONAction]?
    var dragLeftContinuousActions: [BTTJSONAction]?
    var dragRightContinuousActions: [BTTJSONAction]?
    var buttonReleaseActions: [BTTJSONAction]?
    var buttonQuickReleaseActions: [BTTJSONAction]?
    var quickReleaseActions: [BTTJSONAction]?
    var buttonReleaseAfterLongPressActions: [BTTJSONAction]?
    var releaseAfterLongPressActions: [BTTJSONAction]?
    var crownTouchActions: [BTTJSONAction]?
    var crownRotateLeftActions: [BTTJSONAction]?
    var crownRotateRightActions: [BTTJSONAction]?
    var crownRotateLeftContinuousActions: [BTTJSONAction]?
    var crownRotateRightContinuousActions: [BTTJSONAction]?
    var crownClickActions: [BTTJSONAction]?
    var crownReleaseActions: [BTTJSONAction]?
    var additionalData: BTTJSONAdditionalData?
    var rawAdditionalData: BTTJSONRawAdditionalData?
    var repeatDelay: Double?
    var repeatRate: Double?
    var allowDragging: Int?
    var number1: Double?
    var triggerOnDown: Int?
    var shortcutKeyCode: Int?
    var shortcutModifierKeys: Int?
    var keyboardShortcutMinTime: Double?
    var keyboardShortcutMaxTime: Double?
    var keySequence: String?
    var charactersToDeleteAfterwards: Int?
    var keyRemapFromKey: String?
    var keyRemapToKey: String?
    var keyRemapKeyboard: String?
    var wifiName: String?
    var usbDeviceName: String?
    var usbDeviceSerial: String?
    var usbDeviceVendorID: Int?
    var usbDeviceProductID: Int?
    var distributedNotificationName: String?
    var fileChangeType: Int?
    var inputSourceName: String?
    var didOpenURLAddress: String?
    var machineSerialNumber: String?
    var atcCheckInterval: Double?
    var atcTriggerForInitialValue: Int?
    var triggerConditionsData: String?
    var triggerConditionsFormatReadOnly: String?
    var actionType: Int?
    var shortcut: String?
    var shortcutUpDown: String?
    var shortcutApp: String?
    var shortcutAppUnderCursor: String?
    var shortcutSwitchToAppFirst: Int?

    enum CodingKeys: String, CodingKey {
        case uuid = "BTTUUID"
        case triggerType = "BTTTriggerType"
        case triggerClass = "BTTTriggerClass"
        case triggerName = "BTTTriggerName"
        case touchBarButtonName = "BTTTouchBarButtonName"
        case streamDeckButtonName = "BTTStreamDeckButtonName"
        case description = "BTTTriggerTypeDescription"
        case descriptionReadOnly = "BTTTriggerTypeDescriptionReadOnly"
        case gestureConfig = "BTTGestureConfig"
        case triggerConfig = "BTTTriggerConfig"
        case additionalConfiguration = "BTTAdditionalConfiguration"
        case requiredModifierKeys = "BTTRequiredModifierKeys"
        case enabled = "BTTEnabled"
        case actions = "BTTActionsToExecute"
        case additionalActions = "BTTAdditionalActions"
        case longPressActions = "BTTActionCategoryLongPress"
        case touchReleaseActions = "BTTActionCategoryTouchRelease"
        case pressDownActions = "BTTActionCategoryPressDown"
        case firstScrollActions = "BTTActionCategoryFirstScroll"
        case genericDeviceName = "BTTGenericDeviceName"
        case genericDeviceConfiguration = "BTTGenericDeviceConfiguration"
        case dragDownActions = "BTTActionCategoryDragDown"
        case dragUpActions = "BTTActionCategoryDragUp"
        case dragLeftActions = "BTTActionCategoryDragLeft"
        case dragRightActions = "BTTActionCategoryDragRight"
        case dragDownContinuousActions = "BTTActionCategoryDragDownContinuous"
        case dragUpContinuousActions = "BTTActionCategoryDragUpContinuous"
        case dragLeftContinuousActions = "BTTActionCategoryDragLeftContinuous"
        case dragRightContinuousActions = "BTTActionCategoryDragRightContinuous"
        case buttonReleaseActions = "BTTActionCategoryButtonRelease"
        case buttonQuickReleaseActions = "BTTActionCategoryButtonQuickRelease"
        case quickReleaseActions = "BTTActionCategoryQuickRelease"
        case buttonReleaseAfterLongPressActions = "BTTActionCategoryButtonReleaseAfterLongPress"
        case releaseAfterLongPressActions = "BTTActionCategoryReleaseAfterLongPress"
        case crownTouchActions = "BTTActionCategoryLogitechCrownTouch"
        case crownRotateLeftActions = "BTTActionCategoryLogitechCrownRotateLeft"
        case crownRotateRightActions = "BTTActionCategoryLogitechCrownRotateRight"
        case crownRotateLeftContinuousActions = "BTTActionCategoryLogitechCrownRotateLeftCont"
        case crownRotateRightContinuousActions = "BTTActionCategoryLogitechCrownRotateRightCont"
        case crownClickActions = "BTTActionCategoryLogitechCrownClick"
        case crownReleaseActions = "BTTActionCategoryLogitechCrownRelease"
        case additionalData = "BTTAdditionalDataJSON"
        case rawAdditionalData = "BTTAdditionalData"
        case repeatDelay = "BTTRepeatDelay"
        case repeatRate = "BTTRepeatRate"
        case allowDragging = "BTTAllowDragging"
        case number1 = "BTTNumber1"
        case triggerOnDown = "BTTTriggerOnDown"
        case shortcutKeyCode = "BTTShortcutKeyCode"
        case shortcutModifierKeys = "BTTShortcutModifierKeys"
        case keyboardShortcutMinTime = "BTTKeyboardShortcutMinTime"
        case keyboardShortcutMaxTime = "BTTKeyboardShortcutMaxTime"
        case keySequence = "BTTKeySequence"
        case charactersToDeleteAfterwards = "BTTCharactersToDeleteAfterwards"
        case keyRemapFromKey = "BTTKeyRemapFromKey"
        case keyRemapToKey = "BTTKeyRemapToKey"
        case keyRemapKeyboard = "BTTKeyRemapKeyboard"
        case wifiName = "BTTWifiName"
        case usbDeviceName = "BTTUSBDeviceName"
        case usbDeviceSerial = "BTTUSBDeviceSerial"
        case usbDeviceVendorID = "BTTUSBDeviceVendorID"
        case usbDeviceProductID = "BTTUSBDeviceProductID"
        case distributedNotificationName = "BTTDistributedNotificationName"
        case fileChangeType = "BTTFileChangeType"
        case inputSourceName = "BTTInputSourceName"
        case didOpenURLAddress = "BTTDidOpenURLAdress"
        case machineSerialNumber = "BTTMachineSerialNumber"
        case atcCheckInterval = "BTTATCCheckInterval"
        case atcTriggerForInitialValue = "BTTATCTriggerForInitialValue"
        case triggerConditionsData = "BTTTriggerConditionsData"
        case triggerConditionsFormatReadOnly = "BTTTriggerConditionsFormatReadOnly"
        case actionType = "BTTPredefinedActionType"
        case shortcut = "BTTShortcutToSend"
        case shortcutUpDown = "BTTShortcutUpDown"
        case shortcutApp = "BTTShortcutApp"
        case shortcutAppUnderCursor = "BTTShortcutAppUnderCursor"
        case shortcutSwitchToAppFirst = "BTTShortcutSwitchToAppFirst"
    }

    var typeDescription: String? {
        descriptionReadOnly ?? description
    }
}

private struct BTTJSONRawAdditionalData: Decodable {
    var value: String? = nil
    var monitoredJS: String? = nil
    var pluginVariables: [String: String] = [:]

    enum CodingKeys: String, CodingKey {
        case monitoredJS = "BTTMonitoredJS"
    }

    init(from decoder: Decoder) throws {
        if let value = try? decoder.singleValueContainer().decode(String.self) {
            self.value = value
            return
        }
        if let value = try? decoder.singleValueContainer().decode(Int.self) {
            self.value = String(value)
            return
        }
        let fixed = try? decoder.container(keyedBy: CodingKeys.self)
        monitoredJS = try? fixed?.decodeIfPresent(String.self, forKey: .monitoredJS)
        let dynamic = try? decoder.container(keyedBy: DynamicCodingKey.self)
        pluginVariables = dynamic.map { container in
            Dictionary(uniqueKeysWithValues: container.allKeys.compactMap { key in
                guard key.stringValue.hasPrefix("plugin_var_"),
                      let value = container.losslessString(forKey: key) else { return nil }
                return (key.stringValue, value)
            })
        } ?? [:]
    }
}

private struct BTTJSONAdditionalData: Decodable {
    var scrollModifierRequiredKeys: Int?

    enum CodingKeys: String, CodingKey {
        case scrollModifierRequiredKeys = "BTTScrollModifierRequiredKeys"
    }
}

private struct BTTTimedConfiguration: Decodable {
    var whenToTrigger: Int?
    var repeatEvery: String?
    var year: String?
    var month: String?
    var day: String?
    var weekday: String?
    var hour: String?
    var minute: String?
    var second: String?

    enum CodingKeys: String, CodingKey {
        case whenToTrigger = "BTTTimedWhenToTrigger"
        case repeatEvery = "BTTTimedRepeatEveryXSeconds"
        case year = "BTTTimedYear"
        case month = "BTTTimedMonth"
        case day = "BTTTimedDay"
        case weekday = "BTTTimedWeekday"
        case hour = "BTTTimedHour"
        case minute = "BTTTimedMinute"
        case second = "BTTTimedSecond"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        whenToTrigger = container.losslessInt(forKey: .whenToTrigger)
        repeatEvery = container.losslessString(forKey: .repeatEvery)
        year = container.losslessString(forKey: .year)
        month = container.losslessString(forKey: .month)
        day = container.losslessString(forKey: .day)
        weekday = container.losslessString(forKey: .weekday)
        hour = container.losslessString(forKey: .hour)
        minute = container.losslessString(forKey: .minute)
        second = container.losslessString(forKey: .second)
    }
}

private struct BTTJSONTriggerConfig: Decodable {
    var drawingName: String?
    var drawingBezierPath: String?
    var requiredDrawingCertainty: String?
    var drawingDirectionShouldMatter: String?
    var midiCommand: Int?
    var midiNumber: Int?
    var midiDeviceName: String?
    var midiChannel: Int?
    var midiValueCondition: String?
    var midiValue: Int?
    var midiActiveNotes: String?
    var bleUUID: String?
    var bleName: String?
    var bleLeaveRSSI: String?
    var sfSymbolName: String?
    var appleScript: String?
    var shellScript: String?
    var streamDeckSerialNumber: String?
    var streamDeckUseFixedRowCol: Int?
    var streamDeckFixedRow: Int?
    var streamDeckFixedCol: Int?

    enum CodingKeys: String, CodingKey {
        case drawingName = "BTTDrawingName"
        case drawingBezierPath = "BTTDrawingBezierPath"
        case requiredDrawingCertainty = "BTTRequiredDrawingCertainty"
        case drawingDirectionShouldMatter = "BTTDrawingDirectionShouldMatter"
        case midiCommand = "BTTMidiCommand"
        case midiCommandType = "BTTMidiCommandType"
        case midiTriggerCommand = "BTTMidiTriggerCommand"
        case midiNumber = "BTTMidiNoteOrControlNumber"
        case midiNote = "BTTMidiNote"
        case midiControlNumber = "BTTMidiControlNumber"
        case midiDeviceName = "BTTMidiTriggerDeviceName"
        case midiChannel = "BTTMidiChannel"
        case midiValueCondition = "BTTMidiValueCondition"
        case midiValue = "BTTMidiValue"
        case midiActiveNotes = "BTTMidiActiveNotes"
        case midiNotes = "BTTNotes"
        case bleUUID = "BTTBTLEUUID"
        case bleName = "BTTBTLEName"
        case bleLeaveRSSI = "BTTBTLELeaveRSSI"
        case sfSymbolName = "BTTTouchBarItemSFSymbolDefaultIcon"
        case appleScript = "BTTTouchBarAppleScriptString"
        case shellScript = "BTTTouchBarShellScriptString"
        case streamDeckSerialNumber = "BTTStreamDeckSN"
        case streamDeckUseFixedRowCol = "BTTStreamDeckUseFixedRowCol"
        case streamDeckFixedRow = "BTTStreamDeckFixedRow"
        case streamDeckFixedCol = "BTTStreamDeckFixedCol"
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        drawingName = try container.decodeIfPresent(String.self, forKey: .drawingName)
        drawingBezierPath = try container.decodeIfPresent(String.self, forKey: .drawingBezierPath)
        requiredDrawingCertainty = container.losslessString(forKey: .requiredDrawingCertainty)
        drawingDirectionShouldMatter = container.losslessString(forKey: .drawingDirectionShouldMatter)
        midiCommand = container.firstInt(forKeys: [.midiCommand, .midiCommandType, .midiTriggerCommand])
        midiNumber = container.firstInt(forKeys: [.midiNumber, .midiNote, .midiControlNumber])
        midiDeviceName = container.losslessString(forKey: .midiDeviceName)
        midiChannel = container.losslessInt(forKey: .midiChannel)
        midiValueCondition = container.losslessString(forKey: .midiValueCondition)
        midiValue = container.losslessInt(forKey: .midiValue)
        midiActiveNotes = container.firstString(forKeys: [.midiActiveNotes, .midiNotes])
        bleUUID = container.losslessString(forKey: .bleUUID)
        bleName = container.losslessString(forKey: .bleName)
        bleLeaveRSSI = container.losslessString(forKey: .bleLeaveRSSI)
        sfSymbolName = container.losslessString(forKey: .sfSymbolName)
        appleScript = container.losslessString(forKey: .appleScript)
        shellScript = container.losslessString(forKey: .shellScript)
        streamDeckSerialNumber = container.losslessString(forKey: .streamDeckSerialNumber)
        streamDeckUseFixedRowCol = container.losslessInt(forKey: .streamDeckUseFixedRowCol)
        streamDeckFixedRow = container.losslessInt(forKey: .streamDeckFixedRow)
        streamDeckFixedCol = container.losslessInt(forKey: .streamDeckFixedCol)
    }

    var midiTrigger: MIDITrigger? {
        guard midiCommand != nil || midiNumber != nil || midiDeviceName != nil ||
              midiChannel != nil || midiValueCondition != nil || midiActiveNotes != nil else { return nil }
        return MIDITrigger(command: midiCommand,
                           number: midiNumber,
                           deviceName: midiDeviceName,
                           channel: midiChannel,
                           valueCondition: midiValueCondition.flatMap { MIDIValueCondition.btt($0, value: midiValue) } ?? .any,
                           requiredActiveNumbers: Set(midiActiveNotes?.matches(of: /\d+/).compactMap { Int($0.output) } ?? []))
    }
}

private struct BTTCustomClickConfig: Decodable {
    var clickCount: Int? = nil
    var clickButton: Int? = nil
    var clickType: String? = nil
    var legacy: String? = nil

    enum CodingKeys: String, CodingKey {
        case clickCount = "BTTClickCount"
        case clickButton = "BTTClickButton"
        case clickType
    }

    init(from decoder: Decoder) throws {
        if let legacy = try? decoder.singleValueContainer().decode(String.self) {
            self.legacy = legacy
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        clickCount = try container.decodeIfPresent(Int.self, forKey: .clickCount)
        clickButton = try container.decodeIfPresent(Int.self, forKey: .clickButton)
        clickType = try container.decodeIfPresent(String.self, forKey: .clickType)
    }
}

private struct LosslessStringDictionary: Decodable {
    var values: [String: String]

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: DynamicCodingKey.self)
        values = Dictionary(uniqueKeysWithValues: container.allKeys.compactMap { key in
            if let value = try? container.decodeIfPresent(String.self, forKey: key) { return (key.stringValue, value) }
            if let value = try? container.decodeIfPresent(Int.self, forKey: key) { return (key.stringValue, String(value)) }
            if let value = try? container.decodeIfPresent(Double.self, forKey: key) { return (key.stringValue, String(value)) }
            if let value = try? container.decodeIfPresent(Bool.self, forKey: key) { return (key.stringValue, value ? "true" : "false") }
            return nil
        })
    }
}

private struct DynamicCodingKey: CodingKey {
    var stringValue: String
    var intValue: Int?

    init?(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        self.stringValue = String(intValue)
        self.intValue = intValue
    }
}

private struct BTTJSONAction: Decodable {
    var type: Int?
    var actionCategory: Int?
    var enabled: Int? = nil
    var shortcut: String?
    var shortcutUpDown: String? = nil
    var shortcutApp: String? = nil
    var shortcutAppUnderCursor: String? = nil
    var shortcutSwitchToAppFirst: Int? = nil
    var shortcutModifierKeys: Int? = nil
    var shortcutKeyCode: Int? = nil
    var clickType: String? = nil
    var clickModifiers: [String]? = nil
    var clickDownUpConfig: String? = nil
    var customClickConfig: BTTCustomClickConfig? = nil
    var customClickUpDownConfig: String? = nil

    enum CodingKeys: String, CodingKey {
        case type = "BTTPredefinedActionType"
        case actionCategory = "BTTActionCategory"
        case enabled = "BTTEnabled"
        case shortcut = "BTTShortcutToSend"
        case shortcutUpDown = "BTTShortcutUpDown"
        case shortcutApp = "BTTShortcutApp"
        case shortcutAppUnderCursor = "BTTShortcutAppUnderCursor"
        case shortcutSwitchToAppFirst = "BTTShortcutSwitchToAppFirst"
        case shortcutModifierKeys = "BTTShortcutModifierKeys"
        case shortcutKeyCode = "BTTShortcutKeyCode"
        case clickType = "BTTClickType"
        case clickModifiers = "BTTModifiers"
        case clickDownUpConfig = "BTTClickDownUpConfig"
        case customClickConfig = "BTTCustomClickConfig"
        case customClickUpDownConfig = "BTTCustomClickUpDownConfig"
    }
}

public struct BTTGestureImporter {
    public static let currentImporterVersion = 61

    public static var defaultDatabaseURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/BetterTouchTool/btt_data_store.v3")
    }

    public static func importProfile(from url: URL = defaultDatabaseURL) -> GestureProfile {
        databaseImport(from: url).profile
    }

    static func databaseImport(from url: URL) -> BTTImportSource {
        (try? databaseSource(from: url)) ?? BTTImportSource()
    }

    static func databaseSource(from url: URL) throws -> BTTImportSource {
        var result = BTTImportSource()
        for row in try rows(from: url) {
            let reason: String
            if !row.isEnabled {
                result.disabled += 1
                reason = "disabled"
            } else if row.gestureType < 0 && row.action == -1 && row.shortcut.isEmpty && !row.hasAdditionalActions {
                reason = "emptyTrigger"
            } else if row.deviceClass != 0 && row.deviceClass != 1 {
                reason = "unsupportedDevice"
            } else if row.hasAdditionalActions {
                reason = "multipleActions"
            } else if row.modifiers != 0 && validRequiredModifiers(row.modifiers) == nil {
                reason = "unsupportedModifiers"
            } else if let candidate = rule(from: row) {
                result.entries.append(.init(rule: candidate, triggerType: row.gestureType,
                                            legacyGesture: row.isTrackpad ? gestureMap[row.gestureType] : nil))
                continue
            } else {
                reason = "unsupportedTriggerOrAction"
            }
            result.issues.append(.init(appBundleID: row.appBundleID, triggerType: row.gestureType,
                                       reason: reason, deviceClass: row.deviceClass))
        }
        return result
    }

    static func presetImport(fromJSON data: Data) throws -> BTTImportSource {
        var result = BTTImportSource()
        for app in try apps(fromJSON: data) {
            for trigger in app.triggers {
                let reason: String
                if trigger.enabled == 0 || actions(from: trigger).first?.enabled == 0 {
                    result.disabled += 1
                    reason = "disabled"
                } else if let modifiers = trigger.requiredModifierKeys, modifiers != 0,
                          validRequiredModifiers(modifiers) == nil {
                    reason = "unsupportedModifiers"
                } else if let rule = touchShortcutRule(from: trigger, app: app, shortcutsOnly: false) {
                    result.entries.append(.init(rule: rule, triggerType: trigger.triggerType))
                    continue
                } else {
                    reason = "unsupportedTriggerOrAction"
                }
                result.issues.append(.init(appBundleID: appBundleID(for: app) ?? "",
                                           triggerType: trigger.triggerType, reason: reason))
            }
        }
        return result
    }

    public static func importProfile(fromJSON data: Data) throws -> GestureProfile {
        let apps = try apps(fromJSON: data)
        let importedRules = apps.flatMap { app in
            app.triggers.flatMap { rules(from: $0, app: app) }
        }
        let scrollModifiers = apps.flatMap { app in
            app.triggers.compactMap { scrollModifierRule(from: $0, app: app) }
        }
        return GestureProfile(rules: importedRules, scrollModifiers: scrollModifiers)
    }

    public static func importTouchShortcuts(fromJSON data: Data) throws -> GestureProfile {
        try touchShortcutImport(fromJSON: data).profile
    }

    static func touchShortcutImport(fromJSON data: Data) throws -> (profile: GestureProfile, skipped: Int) {
        let apps = try apps(fromJSON: data)
        let rules = apps.flatMap { app in
            app.triggers.compactMap { touchShortcutRule(from: $0, app: app) }
        }
        let sourceCount = apps.reduce(0) { $0 + $1.triggers.count }
        return (GestureProfile(rules: rules), max(0, sourceCount - rules.count))
    }

    private static func apps(fromJSON data: Data) throws -> [BTTJSONApp] {
        let decoder = JSONDecoder()
        if let preset = try? decoder.decode(BTTJSONPreset.self, from: data) {
            return preset.content
        }
        if let apps = try? decoder.decode([BTTJSONApp].self, from: data) {
            return apps
        }
        return [BTTJSONApp(appName: nil,
                           appBundleID: nil,
                           triggers: try decoder.decode([BTTJSONTrigger].self, from: data))]
    }

    static func rule(from row: BTTGestureRow) -> GestureRule? {
        guard row.isEnabled, !row.appBundleID.isEmpty else { return nil }
        let gesture: GestureKind?
        let device: TouchDeviceKind?
        // Preserve the old boolean-only row format for legacy mappings. SQLite's
        // ZISTOUCHPAD is a device class, so unknown classes must never become a mouse.
        switch row.deviceClass {
        case 0:
            device = .magicMouse
            gesture = jsonMagicMouseGestureMap[row.gestureType]
        case 1:
            device = .trackpad
            switch row.gestureType {
            case 119: gesture = .trackpadScrollUp
            case 120: gesture = .trackpadScrollDown
            default: gesture = jsonTrackpadGestureMap[row.gestureType]
            }
        case nil where row.isTrackpad:
            device = nil
            gesture = gestureMap[row.gestureType]
        default:
            return nil
        }
        guard let gesture else { return nil }
        let modifiers = ModifierKey.bttKeys(from: row.modifiers)
        if [.trackpadScrollUp, .trackpadScrollDown, .magicMouseScrollUp, .magicMouseScrollDown].contains(gesture),
           modifiers.isEmpty { return nil }
        let action: GestureAction?
        if row.action == -1 || row.action == 264 {
            let keys = shortcutKeys(from: row.shortcut)
            action = keys.isEmpty ? nil : .keyboardShortcut(keys)
        } else {
            action = predefinedTouchAction(row.action)
        }
        guard let action else { return nil }
        return GestureRule(appName: row.appName, appBundleID: row.appBundleID, gesture: gesture,
                           action: action, requiredModifiers: modifiers, touchDevice: device)
    }

    private static func predefinedTouchAction(_ type: Int) -> GestureAction? {
        switch type {
        case 1: .mouseClick(.middle)
        case 2: .commandLeftClick
        case 3: .mouseClick(.left)
        case 4: .mouseClick(.right)
        case 10: .targetedShortcut([.command, .keyN], target: "/System/Library/CoreServices/Finder.app", activate: true)
        case 46: .appSwitcher
        default: nil
        }
    }

    private static func rules(from trigger: BTTJSONTrigger, app: BTTJSONApp) -> [GestureRule] {
        guard trigger.enabled != 0, let bundleID = appBundleID(for: app) else { return [] }
        if let remap = keyRemapTrigger(from: trigger) {
            return [
                GestureRule(
                    appName: app.appName ?? "Global",
                    appBundleID: bundleID,
                    gesture: .keyRemap,
                    action: .keyboardShortcut([remap.to]),
                    configuration: GestureConfiguration(keyRemapTrigger: remap),
                    requiredModifiers: trigger.requiredModifierKeys.map(ModifierKey.bttKeys) ?? [])
            ]
        }
        let device = touchDevice(for: trigger)
        guard device == nil || !hasUnsupportedTouchConditions(trigger) else { return [] }
        return actions(from: trigger).compactMap { actionEntry in
            guard let gesture = gesture(from: trigger, actionCategory: actionEntry.actionCategory),
                let action = action(from: actionEntry)
            else { return nil }
            return GestureRule(
                appName: app.appName ?? "Global",
                appBundleID: bundleID,
                gesture: gesture,
                action: action,
                configuration: configuration(
                    for: gesture,
                    trigger: trigger,
                    actionCategory: actionEntry.actionCategory),
                requiredModifiers: trigger.requiredModifierKeys.map(ModifierKey.bttKeys) ?? [],
                touchDevice: device)
        }
    }

    private static func touchShortcutRule(from trigger: BTTJSONTrigger, app: BTTJSONApp, shortcutsOnly: Bool = true) -> GestureRule? {
        let actionEntries = actions(from: trigger)
        let nestedActions = nestedActions(from: trigger)
        guard trigger.enabled != 0,
            let device = touchDevice(for: trigger), device != .touchBar,
            trigger.shortcutUpDown == nil,
            !((trigger.actionType != nil || trigger.shortcut != nil) && !nestedActions.isEmpty),
            !requiresModifierScopedScroll(trigger) || validRequiredModifiers(trigger.requiredModifierKeys) != nil,
            actionEntries.count == 1,
            let actionEntry = actionEntries.first,
            actionEntry.enabled != 0,
            actionEntry.shortcutUpDown == nil,
            actionEntry.actionCategory == nil || actionEntry.actionCategory == 0
        else { return nil }
        var triggerForImport = trigger
        if legacyDescriptionPreferredTrackpadIDs.contains(trigger.triggerType) {
            triggerForImport.description = nil
        }
        let importedRules = rules(from: triggerForImport, app: app)
        guard let rule = importedRules.first,
            importedRules.count == 1,
            rule.touchDevice == device,
            !shortcutsOnly || isTouchShortcutAction(rule.action)
        else { return nil }
        return rule
    }

    private static func isTouchShortcutAction(_ action: GestureAction) -> Bool {
        switch action {
        case .keyboardShortcut, .targetedShortcut:
            true
        default:
            false
        }
    }

    private static func appBundleID(for app: BTTJSONApp) -> String? {
        if let bundleID = app.appBundleID?.trimmingCharacters(in: .whitespacesAndNewlines), !bundleID.isEmpty {
            return bundleID
        }
        guard let name = app.appName?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty else {
            return "BT.G"
        }
        let globalNames = ["global", "all apps", "all applications", "any application"]
        return globalNames.contains(name.lowercased()) ? "BT.G" : nil
    }

    private static func hasUnsupportedTouchConditions(_ trigger: BTTJSONTrigger) -> Bool {
        guard let conditions = trigger.triggerConditionsData?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return false
        }
        return !conditions.isEmpty && conditions != "{}" && conditions != "[]"
    }

    private static func trackpadScrollGesture(from trigger: BTTJSONTrigger) -> GestureKind? {
        guard touchpadTriggerClasses.contains(trigger.triggerClass),
            let requiredModifiers = validRequiredModifiers(trigger.requiredModifierKeys),
            !requiredModifiers.isEmpty
        else { return nil }
        switch trigger.triggerType {
        case 119: return .trackpadScrollUp
        case 120: return .trackpadScrollDown
        default: return nil
        }
    }

    private static func requiresModifierScopedScroll(_ trigger: BTTJSONTrigger) -> Bool {
        trigger.triggerClass == "BTTTriggerTypeMagicMouse" && (18...19).contains(trigger.triggerType)
    }

    private static func validRequiredModifiers(_ raw: Int?) -> Set<ModifierKey>? {
        guard let raw, raw > 0 else { return nil }
        let knownMask = ModifierKey.allCases.reduce(0) { $0 | $1.bttFlag }
        guard raw & ~knownMask == 0 else { return nil }
        let modifiers = ModifierKey.bttKeys(from: raw)
        return modifiers.isEmpty ? nil : modifiers
    }

    private static func touchDevice(for trigger: BTTJSONTrigger) -> TouchDeviceKind? {
        if trigger.triggerClass == "BTTTriggerTypeMagicMouse" { return .magicMouse }
        guard touchpadTriggerClasses.contains(trigger.triggerClass) else { return nil }
        return trigger.triggerClass == "BTTTriggerTypeTouchBarTrackpad" ? .touchBar : .trackpad
    }

    private static func scrollModifierRule(from trigger: BTTJSONTrigger, app: BTTJSONApp) -> ScrollModifierRule? {
        guard trigger.enabled != 0, normalMouseTriggerClasses.contains(trigger.triggerClass),
            let modifier = scrollModifier(from: trigger),
            let bundleID = appBundleID(for: app)
        else { return nil }
        let flags = trigger.additionalData?.scrollModifierRequiredKeys ?? trigger.requiredModifierKeys ?? -1
        return ScrollModifierRule(
            appName: app.appName ?? "Global",
            appBundleID: bundleID,
            modifier: modifier,
            requiredModifiers: flags < 0 ? [] : ModifierKey.bttKeys(from: flags))
    }

    private static func scrollModifier(from trigger: BTTJSONTrigger) -> ScrollModifier? {
        if trigger.triggerType == 1329 { return .blockHorizontal }
        if trigger.typeDescription == "Scroll Modifier: Block Horizontal Scrolling" { return .blockHorizontal }
        return nil
    }

    private static func actions(from trigger: BTTJSONTrigger) -> [BTTJSONAction] {
        var result = nestedActions(from: trigger)
        if result.isEmpty {
            result = [
                BTTJSONAction(
                    type: trigger.actionType,
                    actionCategory: nil,
                    shortcut: trigger.shortcut,
                    shortcutUpDown: trigger.shortcutUpDown,
                    shortcutApp: trigger.shortcutApp,
                    shortcutAppUnderCursor: trigger.shortcutAppUnderCursor,
                    shortcutSwitchToAppFirst: trigger.shortcutSwitchToAppFirst,
                    shortcutModifierKeys: trigger.shortcutModifierKeys,
                    shortcutKeyCode: trigger.shortcutKeyCode)
            ]
        }
        return result
    }

    private static func nestedActions(from trigger: BTTJSONTrigger) -> [BTTJSONAction] {
        (trigger.actions ?? []) + (trigger.additionalActions ?? []) + categorizedActions(from: trigger)
    }

    private static func categorizedActions(from trigger: BTTJSONTrigger) -> [BTTJSONAction] {
        [
            (2, trigger.longPressActions),
            (3, trigger.touchReleaseActions),
            (17, trigger.pressDownActions),
            (21, trigger.dragDownActions),
            (22, trigger.dragUpActions),
            (23, trigger.dragLeftActions),
            (24, trigger.dragRightActions),
            (25, trigger.dragDownContinuousActions),
            (26, trigger.dragUpContinuousActions),
            (27, trigger.dragLeftContinuousActions),
            (28, trigger.dragRightContinuousActions),
            (31, trigger.buttonReleaseActions),
            (32, trigger.buttonQuickReleaseActions),
            (32, trigger.quickReleaseActions),
            (33, trigger.buttonReleaseAfterLongPressActions),
            (33, trigger.releaseAfterLongPressActions),
            (39, trigger.firstScrollActions),
            (44, trigger.crownTouchActions),
            (42, trigger.crownRotateLeftActions),
            (43, trigger.crownRotateRightActions),
            (40, trigger.crownRotateLeftContinuousActions),
            (41, trigger.crownRotateRightContinuousActions),
            (45, trigger.crownClickActions),
            (46, trigger.crownReleaseActions),
        ].flatMap { category, actions in
            (actions ?? []).map {
                var action = $0
                action.actionCategory = action.actionCategory ?? category
                return action
            }
        }
    }

    private static func gesture(from trigger: BTTJSONTrigger) -> GestureKind? {
        gesture(from: trigger, actionCategory: nil)
    }

    private static func gesture(from trigger: BTTJSONTrigger, actionCategory: Int?) -> GestureKind? {
        if touchpadTriggerClasses.contains(trigger.triggerClass) {
            if trigger.triggerClass == "BTTTriggerTypeTouchBarTrackpad",
                let gesture = touchBarGestureMap[trigger.triggerType]
            {
                return gesture
            }
            if let gesture = trackpadScrollGesture(from: trigger) {
                return gesture
            }
            guard !jsonTrackpadScrollTypes.contains(trigger.triggerType) else { return nil }
            if let description = trigger.descriptionReadOnly,
                let gesture = trackpadGesture(fromDescription: description)
            {
                return touchTimedGesture(for: gesture, actionCategory: actionCategory) ?? gesture
            }
            if legacyDescriptionPreferredTrackpadIDs.contains(trigger.triggerType),
                let description = trigger.description,
                let gesture = trackpadGesture(fromDescription: description)
            {
                return touchTimedGesture(for: gesture, actionCategory: actionCategory) ?? gesture
            }
            if let gesture = jsonTrackpadGestureMap[trigger.triggerType] {
                return touchTimedGesture(for: gesture, actionCategory: actionCategory) ?? gesture
            }
            return nil
        }
        if trigger.triggerClass == "BTTTriggerTypeMagicMouse" {
            guard let gesture = magicMouseGesture(from: trigger) else { return nil }
            return touchTimedGesture(for: gesture, actionCategory: actionCategory) ?? gesture
        }
        if normalMouseTriggerClasses.contains(trigger.triggerClass) {
            if actionCategory == 39, let combo = normalMouseScrollButtonCombo(from: trigger) {
                return normalMouseFirstScrollGesture(from: combo.gesture)
            }
            if actionCategory == 39, let firstScroll = normalMouseFirstScrollGesture(from: trigger.triggerType) {
                return firstScroll
            }
            if let categorized = normalMouseCategorizedGesture(from: actionCategory) {
                return categorized
            }
            if let combo = normalMouseScrollButtonCombo(from: trigger) {
                return combo.gesture
            }
            if normalMouseButtonCombo(from: trigger) != nil {
                return .normalMouseButtonCombo
            }
            return normalMouseGesture(from: trigger.triggerType)
        }
        if trigger.triggerClass == "BTTTriggerTypeTouchBar" {
            return touchBarGestureMap[trigger.triggerType]
        }
        if trigger.triggerClass == "BTTTriggerTypeStreamDeck" {
            return streamDeckGestureMap[trigger.triggerType]
        }
        if trigger.triggerClass == "BTTTriggerTypeMIDI", trigger.triggerType == 650 {
            return .midiTrigger
        }
        if trigger.triggerClass == "BTTTriggerTypeGenericDevice" {
            return genericDeviceGestureMap[trigger.triggerType]
        }
        if trigger.triggerClass == "BTTTriggerTypeKeyboardShortcut", trigger.triggerType == 0 {
            return .keyboardShortcutTrigger
        }
        if trigger.triggerClass == "BTTTriggerTypeKeySequence", trigger.triggerType == 624 {
            return .keySequence
        }
        if trigger.triggerClass == "BTTTriggerTypeNotchBar" {
            return notchBarGestureMap[trigger.triggerType]
        }
        if trigger.triggerClass == "BTTTriggerTypeFloatingMenu" {
            return floatingMenuGestureMap[trigger.triggerType]
        }
        if trigger.triggerClass == "BTTTriggerTypeOtherTriggers" {
            if trigger.triggerType == 805 { return .keyRemap }
            if let gesture = logitechCraftCrownGesture(from: trigger, actionCategory: actionCategory) { return gesture }
            if trigger.triggerType == 837 { return .triggerPlugin }
            if let gesture = aiTriggerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = namedTriggerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = menuBarIconGestureMap[trigger.triggerType] { return gesture }
            if let gesture = notchPointerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = screenPointerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = windowPointerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = batteryGestureMap[trigger.triggerType] { return gesture }
            if let gesture = wifiGestureMap[trigger.triggerType] { return gesture }
            if let gesture = applicationEventGestureMap[trigger.triggerType] { return gesture }
            if let gesture = systemEventGestureMap[trigger.triggerType] { return gesture }
            if let gesture = displayGestureMap[trigger.triggerType] { return gesture }
            if let gesture = usbDeviceGestureMap[trigger.triggerType] { return gesture }
            if let gesture = bluetoothDeviceGestureMap[trigger.triggerType] { return gesture }
            if let gesture = bleProximityGestureMap[trigger.triggerType] { return gesture }
            if let gesture = distributedNotificationGestureMap[trigger.triggerType] { return gesture }
            if let gesture = fileChangeGestureMap[trigger.triggerType] { return gesture }
            if let gesture = inputSourceGestureMap[trigger.triggerType] { return gesture }
            if let gesture = didOpenURLGestureMap[trigger.triggerType] { return gesture }
            if let gesture = dataTriggerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = variableTriggerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = audioDeviceGestureMap[trigger.triggerType] { return gesture }
            if let gesture = powerModeGestureMap[trigger.triggerType] { return gesture }
            if let gesture = notificationTriggerGestureMap[trigger.triggerType] { return gesture }
            if let gesture = scriptConditionGestureMap[trigger.triggerType] { return gesture }
            if let gesture = dateTimeGestureMap[trigger.triggerType] { return gesture }
            if let gesture = machineGestureMap[trigger.triggerType] { return gesture }
            if let gesture = conditionalActivationGestureMap[trigger.triggerType] { return gesture }
            if let gesture = bttMobileGestureMap[trigger.triggerType] { return gesture }
            if let gesture = dockIconGestureMap[trigger.triggerType] { return gesture }
            if let gesture = finderContextMenuGestureMap[trigger.triggerType] { return gesture }
            if let gesture = inputTextGestureMap[trigger.triggerType] { return gesture }
            return sensorGestureMap[trigger.triggerType]
        }
        if siriRemoteTriggerClasses.contains(trigger.triggerClass) {
            guard let gesture = siriRemoteGestureMap[trigger.triggerType] else { return nil }
            return siriRemoteTimedGesture(for: gesture, actionCategory: actionCategory) ?? gesture
        }
        if trigger.triggerClass == "BTTTriggerTypeDrawings", trigger.triggerType == 620 {
            return .customDrawing
        }
        return nil
    }

    private static func magicMouseGesture(from trigger: BTTJSONTrigger) -> GestureKind? {
        if let description = trigger.descriptionReadOnly,
            let gesture = jsonMagicMouseDescriptionMap[description]
        {
            return gesture
        }
        if magicMouseDescriptionPreferredIDs.contains(trigger.triggerType),
            let description = trigger.description,
            let gesture = jsonMagicMouseDescriptionMap[description]
        {
            return gesture
        }
        if let gesture = jsonMagicMouseGestureMap[trigger.triggerType] {
            return gesture
        }
        if let description = trigger.description,
            let gesture = jsonMagicMouseDescriptionMap[description]
        {
            return gesture
        }
        return nil
    }

    private static func trackpadGesture(fromDescription description: String) -> GestureKind? {
        if let gesture = jsonTrackpadDescriptionMap[description] {
            return gesture
        }
        if description.hasPrefix("First Touch With "),
           firstTouchThenReleaseCounts(from: description) != nil {
            return .firstTouchThenRelease
        }
        return nil
    }

    private static func action(from action: BTTJSONAction) -> GestureAction? {
        guard let type = action.type else { return nil }
        if let predefined = predefinedTouchAction(type) { return predefined }
        switch type {
        case 54:
            return .mouseClick(.left, clickCount: 2)
        case 87:
            return .mouseClick(.left, modifiers: [.control])
        case 88:
            return .mouseClick(.left, modifiers: [.option])
        case 111:
            return .mouseClick(.left, modifiers: [.command, .shift])
        case 119:
            return customMouseClickAction(from: action)
        case 149:
            return .mouseClick(.left, clickCount: 2, modifiers: [.command])
        case 128:
            guard action.shortcutUpDown == nil,
                let target = targetedShortcutTarget(from: action),
                let keys = nonEmptyShortcutKeys(from: action)
            else { return nil }
            return .targetedShortcut(keys, target: target.path, activate: target.activate)
        case 264:
            guard action.shortcutUpDown == nil,
                action.shortcutApp == nil,
                action.shortcutAppUnderCursor == nil,
                action.shortcutSwitchToAppFirst == nil
            else { return nil }
            let keys = shortcutKeys(from: action)
            return keys.isEmpty ? nil : .keyboardShortcut(keys)
        case 33...44:
            return functionKeyAction(type)
        case 60:
            return .keyboardShortcut([.pageUp])
        case 61:
            return .keyboardShortcut([.pageDown])
        case 62:
            return .keyboardShortcut([.home])
        case 63:
            return .keyboardShortcut([.end])
        case 64:
            return .keyboardShortcut([.forwardDelete])
        case 189:
            return .keyboardShortcut([.escape])
        default:
            return nil
        }
    }

    private static func nonEmptyShortcutKeys(from action: BTTJSONAction) -> [ShortcutKey]? {
        let keys = shortcutKeys(from: action)
        return keys.isEmpty ? nil : keys
    }

    private static func targetedShortcutTarget(from action: BTTJSONAction) -> (path: String, activate: Bool)? {
        let target: String
        if let underCursor = action.shortcutAppUnderCursor?.trimmingCharacters(in: .whitespacesAndNewlines), !underCursor.isEmpty
        {
            if underCursor.caseInsensitiveCompare("active app") == .orderedSame {
                target = underCursor
            } else {
                let components = underCursor.split(separator: ".")
                guard components.count >= 2,
                    components.allSatisfy({ component in
                        !component.isEmpty
                            && component.allSatisfy {
                                $0.isLetter || $0.isNumber || $0 == "-" || $0 == "_"
                            }
                    })
                else { return nil }
                target = underCursor
            }
        } else if let app = action.shortcutApp?.trimmingCharacters(in: .whitespacesAndNewlines),
            app.hasPrefix("/"), app.hasSuffix(".app")
        {
            target = app
        } else {
            return nil
        }

        if let switchToAppFirst = action.shortcutSwitchToAppFirst,
            switchToAppFirst != 0, switchToAppFirst != 1
        {
            return nil
        }
        return (target, action.shortcutSwitchToAppFirst == 1)
    }

    private static func shortcutKeys(from action: BTTJSONAction) -> [ShortcutKey] {
        if let shortcut = action.shortcut {
            return shortcutKeys(from: shortcut)
        }
        guard let code = action.shortcutKeyCode, let key = keyMap[code] else { return [] }
        return modifierShortcutKeys(from: action.shortcutModifierKeys ?? 0) + [key]
    }

    private static func shortcutKeys(from value: String) -> [ShortcutKey] {
        let values = value.split(separator: ",", omittingEmptySubsequences: false)
        let codes = values.compactMap { Int($0.trimmingCharacters(in: .whitespacesAndNewlines)) }
        guard !values.isEmpty, codes.count == values.count else { return [] }
        let keys = codes.compactMap { keyMap[$0] }
        return keys.count == codes.count ? keys : []
    }

    private static func customMouseClickAction(from action: BTTJSONAction) -> GestureAction? {
        guard let click = mouseClick(from: action) else { return nil }
        return .mouseClick(click.button,
                           clickCount: click.count,
                           modifiers: customClickModifiers(from: action),
                           phase: customClickPhase(from: action))
    }

    private static func mouseClick(from action: BTTJSONAction) -> (button: MouseClickButton, count: Int)? {
        if let count = action.customClickConfig?.clickCount, !GestureActionExecutor.validClickCounts.contains(count) { return nil }
        if let clickType = action.clickType ?? action.customClickConfig?.clickType {
            return mouseClick(fromType: clickType)
        }
        if let config = action.customClickConfig,
           let button = config.clickButton.flatMap(mouseButton(from:)) {
            return (button, config.clickCount ?? 1)
        }
        return action.customClickConfig?.legacy.flatMap(legacyMouseClick)
    }

    private static func mouseClick(fromType type: String) -> (button: MouseClickButton, count: Int)? {
        switch type {
        case "left": (.left, 1)
        case "right": (.right, 1)
        case "middle": (.middle, 1)
        case "double_left": (.left, 2)
        case "triple_left": (.left, 3)
        case "button3": (.button3, 1)
        case "button4": (.button4, 1)
        case "button5": (.button5, 1)
        case "button6": (.button6, 1)
        case "button7": (.button7, 1)
        case "button8": (.button8, 1)
        default: nil
        }
    }

    private static func legacyMouseClick(from config: String) -> (button: MouseClickButton, count: Int)? {
        let code = String(config.prefix { $0 == "-" || $0.isNumber }.prefix(4))
        if code.hasPrefix("100") { return (.left, 1) }
        if code.hasPrefix("010") { return (.middle, 1) }
        if code.hasPrefix("001") { return (.right, 1) }
        if code.hasPrefix("200") { return (.left, 2) }
        if code.hasPrefix("300") { return (.left, 3) }
        if code.hasPrefix("-300") { return (.button3, 1) }
        if code.hasPrefix("500") { return (.button4, 1) }
        return nil
    }

    private static func mouseButton(from index: Int) -> MouseClickButton? {
        switch index {
        case 0: .left
        case 1: .right
        case 2: .middle
        case 3: .button3
        case 4: .button4
        case 5: .button5
        case 6: .button6
        case 7: .button7
        case 8: .button8
        default: nil
        }
    }

    private static func customClickPhase(from action: BTTJSONAction) -> MouseClickPhase {
        switch action.clickDownUpConfig ?? action.customClickUpDownConfig {
        case "downOnly", "1": .down
        case "upOnly", "2": .up
        default: .click
        }
    }

    private static func customClickModifiers(from action: BTTJSONAction) -> [ShortcutKey] {
        var result = action.clickModifiers?.compactMap(customClickModifier) ?? []
        if let legacy = action.customClickConfig?.legacy {
            result += legacyCustomClickModifiers(from: legacy)
        }
        return result
    }

    private static func customClickModifier(from name: String) -> ShortcutKey? {
        switch name {
        case "shift": .shift
        case "control", "left_control": .control
        case "right_control": .rightControl
        case "option", "left_option": .option
        case "right_option": .rightOption
        case "command", "left_command": .command
        case "right_command": .rightCommand
        case "function": .function
        default: nil
        }
    }

    private static func legacyCustomClickModifiers(from config: String) -> [ShortcutKey] {
        let digits = config.drop { $0 == "-" || $0.isNumber == false }
        guard let bitmask = Int(digits.dropFirst(3)), bitmask > 0 else { return [] }
        return [
            (1 << 0, ShortcutKey.control),
            (1 << 13, .rightControl),
            (1 << 5, .option),
            (1 << 6, .rightOption),
            (1 << 3, .command),
            (1 << 4, .rightCommand),
            (1 << 17, .shift),
            (1 << 23, .function),
        ].compactMap { bitmask & $0.0 != 0 ? $0.1 : nil }
    }

    private static func modifierShortcutKeys(from flags: Int) -> [ShortcutKey] {
        [
            (ModifierKey.command, ShortcutKey.command),
            (.shift, .shift),
            (.option, .option),
            (.control, .control),
            (.function, .function),
        ].compactMap { flags & $0.0.bttFlag != 0 ? $0.1 : nil }
    }

    private static func functionKeyAction(_ type: Int) -> GestureAction? {
        let keys: [ShortcutKey] = [.f1, .f2, .f3, .f4, .f5, .f6, .f7, .f8, .f9, .f10, .f11, .f12]
        return .keyboardShortcut([keys[type - 33]])
    }

    private static func configuration(for gesture: GestureKind,
                                      trigger: BTTJSONTrigger,
                                      actionCategory: Int? = nil) -> GestureConfiguration? {
        if gesture == .customDrawing, let config = trigger.triggerConfig {
            return GestureConfiguration(
                drawingName: config.drawingName,
                drawingPoints: config.drawingBezierPath.flatMap(drawingPoints),
                drawingMinimumScore: config.requiredDrawingCertainty.flatMap(Double.init),
                drawingDirectionMatters: config.drawingDirectionShouldMatter.map { $0 != "0" }
            )
        }
        if let button = normalMouseButton(trigger.triggerType)?.button {
            return GestureConfiguration(mouseButtonNumber: button)
        }
        if let button = normalMouseScrollButtonCombo(from: trigger)?.button {
            return GestureConfiguration(mouseButtonNumber: button)
        }
        if let buttons = normalMouseButtonCombo(from: trigger) {
            return GestureConfiguration(mouseButtonNumbers: buttons)
        }
        if gesture == .firstTouchThenRelease, let counts = firstTouchThenReleaseCounts(from: trigger.typeDescription) {
            return GestureConfiguration(firstTouchFingerCount: counts.first, releasedFingerCount: counts.released)
        }
        if gesture == .customTapSequence, let sequence = customTapSequence(from: trigger) {
            return GestureConfiguration(customTapSequence: sequence)
        }
        if gesture == .midiTrigger, var midiTrigger = trigger.triggerConfig?.midiTrigger {
            midiTrigger.repeatDelay = trigger.repeatDelay.map { max(0, $0) }
            midiTrigger.repeatRate = trigger.repeatRate.map { max(0, $0) }
            return GestureConfiguration(midiTrigger: midiTrigger)
        }
        if gesture == .genericDeviceTrigger, let genericTrigger = genericDeviceTrigger(from: trigger) {
            return GestureConfiguration(genericDeviceTrigger: genericTrigger)
        }
        if gesture == .keyboardShortcutTrigger, let keyboardTrigger = keyboardShortcutTrigger(from: trigger) {
            return GestureConfiguration(keyboardShortcutTrigger: keyboardTrigger)
        }
        if gesture == .keySequence, let keySequenceTrigger = keySequenceTrigger(from: trigger) {
            return GestureConfiguration(keySequenceTrigger: keySequenceTrigger)
        }
        if gesture == .keyRemap, let remap = keyRemapTrigger(from: trigger) {
            return GestureConfiguration(keyRemapTrigger: remap)
        }
        if let screenPointerTrigger = screenPointerTrigger(from: trigger, gesture: gesture) {
            return GestureConfiguration(screenPointerTrigger: screenPointerTrigger)
        }
        if let windowPointerTrigger = windowPointerTrigger(from: trigger, gesture: gesture) {
            return GestureConfiguration(windowPointerTrigger: windowPointerTrigger)
        }
        if let notchPointerTrigger = notchPointerTrigger(from: trigger, gesture: gesture) {
            return GestureConfiguration(notchPointerTrigger: notchPointerTrigger)
        }
        if let batteryTrigger = batteryTrigger(from: trigger) {
            return GestureConfiguration(batteryTrigger: batteryTrigger)
        }
        if let wifiTrigger = wifiTrigger(from: trigger) {
            return GestureConfiguration(wifiTrigger: wifiTrigger)
        }
        if let applicationEventTrigger = applicationEventTrigger(from: trigger) {
            return GestureConfiguration(applicationEventTrigger: applicationEventTrigger)
        }
        if let systemEventTrigger = systemEventTrigger(from: trigger) {
            return GestureConfiguration(systemEventTrigger: systemEventTrigger)
        }
        if let displayTrigger = displayTrigger(from: trigger) {
            return GestureConfiguration(displayTrigger: displayTrigger)
        }
        if let usbDeviceTrigger = usbDeviceTrigger(from: trigger) {
            return GestureConfiguration(usbDeviceTrigger: usbDeviceTrigger)
        }
        if let bluetoothDeviceTrigger = bluetoothDeviceTrigger(from: trigger) {
            return GestureConfiguration(bluetoothDeviceTrigger: bluetoothDeviceTrigger)
        }
        if let bleProximityTrigger = bleProximityTrigger(from: trigger) {
            return GestureConfiguration(bleProximityTrigger: bleProximityTrigger)
        }
        if let distributedNotificationTrigger = distributedNotificationTrigger(from: trigger) {
            return GestureConfiguration(distributedNotificationTrigger: distributedNotificationTrigger)
        }
        if let fileChangeTrigger = fileChangeTrigger(from: trigger) {
            return GestureConfiguration(fileChangeTrigger: fileChangeTrigger)
        }
        if let inputSourceTrigger = inputSourceTrigger(from: trigger) {
            return GestureConfiguration(inputSourceTrigger: inputSourceTrigger)
        }
        if let didOpenURLTrigger = didOpenURLTrigger(from: trigger) {
            return GestureConfiguration(didOpenURLTrigger: didOpenURLTrigger)
        }
        if let dataTrigger = dataTrigger(from: trigger) {
            return GestureConfiguration(dataTrigger: dataTrigger)
        }
        if let variableTrigger = variableTrigger(from: trigger) {
            return GestureConfiguration(variableTrigger: variableTrigger)
        }
        if let audioDeviceTrigger = audioDeviceTrigger(from: trigger) {
            return GestureConfiguration(audioDeviceTrigger: audioDeviceTrigger)
        }
        if let powerModeTrigger = powerModeTrigger(from: trigger) {
            return GestureConfiguration(powerModeTrigger: powerModeTrigger)
        }
        if let notificationTrigger = notificationTrigger(from: trigger) {
            return GestureConfiguration(notificationTrigger: notificationTrigger)
        }
        if let scriptConditionTrigger = scriptConditionTrigger(from: trigger) {
            return GestureConfiguration(scriptConditionTrigger: scriptConditionTrigger)
        }
        if let dateTimeTrigger = dateTimeTrigger(from: trigger) {
            return GestureConfiguration(dateTimeTrigger: dateTimeTrigger)
        }
        if let machineTrigger = machineTrigger(from: trigger) {
            return GestureConfiguration(machineTrigger: machineTrigger)
        }
        if let conditionalActivationTrigger = conditionalActivationTrigger(from: trigger) {
            return GestureConfiguration(conditionalActivationTrigger: conditionalActivationTrigger)
        }
        if let bttMobileTrigger = bttMobileTrigger(from: trigger) {
            return GestureConfiguration(bttMobileTrigger: bttMobileTrigger)
        }
        if let dockIconTrigger = dockIconTrigger(from: trigger) {
            return GestureConfiguration(dockIconTrigger: dockIconTrigger)
        }
        if let finderContextMenuTrigger = finderContextMenuTrigger(from: trigger) {
            return GestureConfiguration(finderContextMenuTrigger: finderContextMenuTrigger)
        }
        if let inputTextTrigger = inputTextTrigger(from: trigger) {
            return GestureConfiguration(inputTextTrigger: inputTextTrigger)
        }
        if let logitechCraftCrownTrigger = logitechCraftCrownTrigger(from: trigger, gesture: gesture) {
            return GestureConfiguration(logitechCraftCrownTrigger: logitechCraftCrownTrigger)
        }
        if let triggerPlugin = triggerPlugin(from: trigger) {
            return GestureConfiguration(triggerPlugin: triggerPlugin)
        }
        if let aiTrigger = aiTrigger(from: trigger) {
            return GestureConfiguration(aiTrigger: aiTrigger)
        }
        if let namedTrigger = namedTrigger(from: trigger) {
            return GestureConfiguration(namedTrigger: namedTrigger)
        }
        if let menuBarIconTrigger = menuBarIconTrigger(from: trigger) {
            return GestureConfiguration(menuBarIconTrigger: menuBarIconTrigger)
        }
        if let surfaceItemTrigger = surfaceItemTrigger(from: trigger) {
            return GestureConfiguration(surfaceItemTrigger: surfaceItemTrigger)
        }
        if let streamDeckTrigger = streamDeckTrigger(from: trigger, gesture: gesture, actionCategory: actionCategory) {
            return GestureConfiguration(streamDeckTrigger: streamDeckTrigger)
        }
        if let sensorTrigger = sensorTrigger(from: trigger) {
            return GestureConfiguration(sensorTrigger: sensorTrigger)
        }
        guard let value = trigger.additionalConfiguration.flatMap(Double.init) else { return nil }
        if gesture.isLongTouch { return GestureConfiguration(longTouchDuration: min(max(value, 0.1), 5.0)) }
        if gesture.isCircle { return GestureConfiguration(circleCompletion: min(max(value, 0.5), 20.0)) }
        return nil
    }

    private static func firstTouchThenReleaseCounts(from description: String?) -> (first: Int, released: Int)? {
        guard let description else { return nil }
        let numbers = description.matches(of: /\d+/).compactMap { Int($0.output) }
        guard numbers.count >= 2 else { return nil }
        return (numbers[0], numbers[1])
    }

    private static func customTapSequence(from trigger: BTTJSONTrigger) -> [Int]? {
        [trigger.typeDescription, trigger.gestureConfig, trigger.additionalConfiguration]
            .lazy
            .compactMap(fourFingerSequence)
            .first
    }

    private static func genericDeviceTrigger(from trigger: BTTJSONTrigger) -> GenericDeviceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeGenericDevice" else { return nil }
        var values = trigger.genericDeviceConfiguration?.values ?? [:]
        let command = values.removeValue(forKey: "command")
        let analyzerScript = firstRemovedValue(
            from: &values,
            keys: ["analyzerScript", "javascript", "javaScript", "script", "BTTGenericDeviceAnalyzerScript"]
        )
        guard trigger.genericDeviceName != nil || command != nil || !values.isEmpty else { return nil }
        return GenericDeviceTrigger(deviceName: trigger.genericDeviceName,
                                    command: command,
                                    requiredValues: values,
                                    analyzerScript: analyzerScript)
    }

    private static func firstRemovedValue(from values: inout [String: String],
                                          keys: [String]) -> String? {
        for key in keys {
            if let value = values.removeValue(forKey: key) { return value }
        }
        return nil
    }

    private static func keyboardShortcutTrigger(from trigger: BTTJSONTrigger) -> KeyboardShortcutTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeKeyboardShortcut",
              let code = trigger.shortcutKeyCode,
              let key = keyMap[code] else { return nil }
        let keys = Set(modifierShortcutKeys(from: trigger.shortcutModifierKeys ?? 0) + [key])
        return KeyboardShortcutTrigger(keys: keys,
                                       triggerOnDown: trigger.triggerOnDown != 0,
                                       minHoldTime: trigger.keyboardShortcutMinTime,
                                       maxHoldTime: trigger.keyboardShortcutMaxTime)
    }

    private static func keySequenceTrigger(from trigger: BTTJSONTrigger) -> KeySequenceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeKeySequence",
              let sequence = trigger.keySequence else { return nil }
        let keys = sequenceKeys(from: sequence)
        guard !keys.isEmpty else { return nil }
        return KeySequenceTrigger(keys: keys, deleteTypedCharacters: trigger.charactersToDeleteAfterwards ?? 0)
    }

    private static func keyRemapTrigger(from trigger: BTTJSONTrigger) -> KeyRemapTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              trigger.triggerType == 805,
              let from = trigger.keyRemapFromKey.flatMap(remapKey),
              let to = trigger.keyRemapToKey.flatMap(remapKey) else { return nil }
        return KeyRemapTrigger(from: from, to: to, keyboardIdentifier: trigger.keyRemapKeyboard)
    }

    private static func screenPointerTrigger(from trigger: BTTJSONTrigger,
                                             gesture: GestureKind) -> ScreenPointerTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let spec = screenPointerSpecMap[gesture] else { return nil }
        return ScreenPointerTrigger(target: spec.target,
                                    phase: spec.phase,
                                    repeatDelay: trigger.repeatDelay ?? 0,
                                    allowDragging: trigger.allowDragging == 1)
    }

    private static func windowPointerTrigger(from trigger: BTTJSONTrigger,
                                             gesture: GestureKind) -> WindowPointerTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let spec = windowPointerSpecMap[gesture] else { return nil }
        return WindowPointerTrigger(target: spec.target, click: spec.click)
    }

    private static func notchPointerTrigger(from trigger: BTTJSONTrigger,
                                            gesture: GestureKind) -> NotchPointerTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = notchPointerKindMap[gesture] else { return nil }
        return NotchPointerTrigger(kind: kind)
    }

    private static func batteryTrigger(from trigger: BTTJSONTrigger) -> BatteryTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = batteryKindMap[trigger.triggerType] else { return nil }
        let threshold = (trigger.triggerType == 706 || trigger.triggerType == 707)
            ? trigger.additionalConfiguration.flatMap(Double.init)
            : nil
        return BatteryTrigger(kind: kind, threshold: threshold)
    }

    private static func wifiTrigger(from trigger: BTTJSONTrigger) -> WiFiTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = wifiKindMap[trigger.triggerType] else { return nil }
        return WiFiTrigger(kind: kind, ssid: trigger.wifiName)
    }

    private static func applicationEventTrigger(from trigger: BTTJSONTrigger) -> ApplicationEventTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = applicationEventKindMap[trigger.triggerType] else { return nil }
        let appPath = (670...673).contains(trigger.triggerType)
            ? normalizedAppPath(from: trigger.additionalConfiguration)
            : nil
        return ApplicationEventTrigger(kind: kind, appPath: appPath)
    }

    private static func systemEventTrigger(from trigger: BTTJSONTrigger) -> SystemEventTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = systemEventKindMap[trigger.triggerType] else { return nil }
        return SystemEventTrigger(kind: kind)
    }

    private static func displayTrigger(from trigger: BTTJSONTrigger) -> DisplayTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = displayKindMap[trigger.triggerType] else { return nil }
        return DisplayTrigger(kind: kind, namePattern: trigger.additionalConfiguration)
    }

    private static func usbDeviceTrigger(from trigger: BTTJSONTrigger) -> USBDeviceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = usbDeviceKindMap[trigger.triggerType] else { return nil }
        return USBDeviceTrigger(kind: kind,
                                namePattern: trigger.usbDeviceName,
                                serial: trigger.usbDeviceSerial,
                                vendorID: trigger.usbDeviceVendorID,
                                productID: trigger.usbDeviceProductID)
    }

    private static func bluetoothDeviceTrigger(from trigger: BTTJSONTrigger) -> BluetoothDeviceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = bluetoothDeviceKindMap[trigger.triggerType] else { return nil }
        return BluetoothDeviceTrigger(kind: kind,
                                      namePattern: trigger.usbDeviceName,
                                      serial: trigger.usbDeviceSerial,
                                      vendorID: trigger.usbDeviceVendorID,
                                      productID: trigger.usbDeviceProductID)
    }

    private static func bleProximityTrigger(from trigger: BTTJSONTrigger) -> BLEProximityTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = bleProximityKindMap[trigger.triggerType] else { return nil }
        let nearRSSI = bleNearRSSI(from: trigger.triggerConfig?.bleLeaveRSSI)
        return BLEProximityTrigger(kind: kind,
                                   identifier: trigger.triggerConfig?.bleUUID ?? trigger.additionalConfiguration,
                                   namePattern: trigger.triggerConfig?.bleName,
                                   nearRSSI: nearRSSI,
                                   awayRSSI: nearRSSI - 6,
                                   outOfRangeTimeout: 15)
    }

    private static func bleNearRSSI(from value: String?) -> Int {
        guard let number = value.flatMap(Double.init) else { return -70 }
        if number <= 0 { return Int(number.rounded()) }
        return Int((-59 - 20 * log10(max(number, 0.1))).rounded())
    }

    private static func distributedNotificationTrigger(from trigger: BTTJSONTrigger) -> DistributedNotificationTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              distributedNotificationGestureMap[trigger.triggerType] != nil else { return nil }
        return DistributedNotificationTrigger(name: trigger.distributedNotificationName)
    }

    private static func fileChangeTrigger(from trigger: BTTJSONTrigger) -> FileChangeTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              fileChangeGestureMap[trigger.triggerType] != nil else { return nil }
        let paths = (trigger.additionalConfiguration ?? "")
            .components(separatedBy: ";;")
            .filter { !$0.isEmpty }
        return FileChangeTrigger(paths: paths,
                                 kind: trigger.fileChangeType.flatMap(FileChangeKind.init(rawValue:)) ?? .all)
    }

    private static func inputSourceTrigger(from trigger: BTTJSONTrigger) -> InputSourceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              inputSourceGestureMap[trigger.triggerType] != nil else { return nil }
        return InputSourceTrigger(name: trigger.inputSourceName)
    }

    private static func didOpenURLTrigger(from trigger: BTTJSONTrigger) -> DidOpenURLTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              didOpenURLGestureMap[trigger.triggerType] != nil else { return nil }
        return DidOpenURLTrigger(pattern: trigger.didOpenURLAddress)
    }

    private static func dataTrigger(from trigger: BTTJSONTrigger) -> DataTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = dataTriggerKindMap[trigger.triggerType] else { return nil }
        return DataTrigger(kind: kind)
    }

    private static func variableTrigger(from trigger: BTTJSONTrigger) -> VariableTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = variableTriggerKindMap[trigger.triggerType] else { return nil }
        return VariableTrigger(kind: kind, name: trigger.additionalConfiguration)
    }

    private static func audioDeviceTrigger(from trigger: BTTJSONTrigger) -> AudioDeviceTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = audioDeviceKindMap[trigger.triggerType] else { return nil }
        return AudioDeviceTrigger(kind: kind)
    }

    private static func powerModeTrigger(from trigger: BTTJSONTrigger) -> PowerModeTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              powerModeGestureMap[trigger.triggerType] != nil else { return nil }
        return PowerModeTrigger(mode: powerMode(from: trigger.gestureConfig))
    }

    private static func notificationTrigger(from trigger: BTTJSONTrigger) -> NotificationTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = notificationTriggerKindMap[trigger.triggerType] else { return nil }
        return NotificationTrigger(kind: kind)
    }

    private static func scriptConditionTrigger(from trigger: BTTJSONTrigger) -> ScriptConditionTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = scriptConditionKindMap[trigger.triggerType] else { return nil }
        return ScriptConditionTrigger(
            kind: kind,
            script: kind == .scriptOutputChanged ? monitoredScript(from: trigger.rawAdditionalData) : nil,
            conditionData: trigger.triggerConditionsData,
            conditionDescription: trigger.triggerConditionsFormatReadOnly,
            checkInterval: trigger.atcCheckInterval ?? 1,
            triggerForInitialValue: trigger.atcTriggerForInitialValue == 1
        )
    }

    private static func monitoredScript(from data: BTTJSONRawAdditionalData?) -> String? {
        if let script = data?.monitoredJS { return script }
        guard let value = data?.value else { return nil }
        let decoded = Data(base64Encoded: value)
            .flatMap { String(data: $0, encoding: .utf8) } ?? value
        guard let jsonData = decoded.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any],
              let script = object["BTTMonitoredJS"] as? String else { return nil }
        return script
    }

    private static func dateTimeTrigger(from trigger: BTTJSONTrigger) -> DateTimeTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              dateTimeGestureMap[trigger.triggerType] != nil else { return nil }
        guard let config = timedConfiguration(from: trigger.additionalConfiguration) else {
            return DateTimeTrigger()
        }
        if config.whenToTrigger == 0,
           let repeatEvery = config.repeatEvery?.trimmingCharacters(in: .whitespacesAndNewlines),
           !repeatEvery.isEmpty {
            if let interval = Double(repeatEvery) {
                return DateTimeTrigger(repeatInterval: interval)
            }
            if let cron = dateTimeTrigger(fromCron: repeatEvery) { return cron }
        }
        return DateTimeTrigger(year: valueSet(config.year, range: 1970...9999),
                               month: valueSet(config.month, range: 1...12),
                               day: valueSet(config.day, range: 1...31),
                               weekday: valueSet(config.weekday, range: 0...6),
                               hour: valueSet(config.hour, range: 0...23),
                               minute: valueSet(config.minute, range: 0...59),
                               second: valueSet(config.second, range: 0...59))
    }

    private static func timedConfiguration(from value: String?) -> BTTTimedConfiguration? {
        guard let data = value?.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(BTTTimedConfiguration.self, from: data)
    }

    private static func dateTimeTrigger(fromCron expression: String) -> DateTimeTrigger? {
        let fields = expression.split { $0 == " " || $0 == "\t" }.map(String.init)
        guard fields.count == 5 || fields.count == 6 else { return nil }
        let values = fields.count == 6 ? fields : ["0"] + fields
        return DateTimeTrigger(month: valueSet(values[4], range: 1...12),
                               day: valueSet(values[3], range: 1...31),
                               weekday: valueSet(values[5], range: 0...6),
                               hour: valueSet(values[2], range: 0...23),
                               minute: valueSet(values[1], range: 0...59),
                               second: valueSet(values[0], range: 0...59))
    }

    private static func valueSet(_ value: String?, range: ClosedRange<Int>) -> Set<Int>? {
        guard let value else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed != "*" else { return nil }
        let values = trimmed.split(separator: ",").flatMap { expandedValues(in: String($0), range: range) }
        return values.isEmpty ? nil : Set(values)
    }

    private static func expandedValues(in token: String, range: ClosedRange<Int>) -> [Int] {
        let parts = token.split(separator: "/", maxSplits: 1).map(String.init)
        let step = parts.count == 2 ? max(Int(parts[1]) ?? 1, 1) : 1
        let base = parts[0]
        let bounds: ClosedRange<Int>?
        if base == "*" {
            bounds = range
        } else if let dash = base.firstIndex(of: "-"),
                  let start = Int(base[..<dash]),
                  let end = Int(base[base.index(after: dash)...]) {
            bounds = max(start, range.lowerBound)...min(end, range.upperBound)
        } else if let value = Int(base), range.contains(value) {
            bounds = value...value
        } else {
            bounds = nil
        }
        guard let bounds, bounds.lowerBound <= bounds.upperBound else { return [] }
        return stride(from: bounds.lowerBound, through: bounds.upperBound, by: step).map { $0 }
    }

    private static func machineTrigger(from trigger: BTTJSONTrigger) -> MachineTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              machineGestureMap[trigger.triggerType] != nil else { return nil }
        return MachineTrigger(serialNumber: trigger.machineSerialNumber)
    }

    private static func conditionalActivationTrigger(from trigger: BTTJSONTrigger) -> ConditionalActivationTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = conditionalActivationKindMap[trigger.triggerType] else { return nil }
        return ConditionalActivationTrigger(kind: kind, name: nonEmptyName(
            trigger.gestureConfig,
            trigger.additionalConfiguration,
            trigger.description
        ))
    }

    private static func bttMobileTrigger(from trigger: BTTJSONTrigger) -> BTTMobileTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = bttMobileKindMap[trigger.triggerType] else { return nil }
        return BTTMobileTrigger(kind: kind, deviceName: nonEmptyName(
            trigger.gestureConfig,
            trigger.additionalConfiguration,
            trigger.description
        ))
    }

    private static func dockIconTrigger(from trigger: BTTJSONTrigger) -> DockIconTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              dockIconGestureMap[trigger.triggerType] != nil else { return nil }
        return DockIconTrigger()
    }

    private static func finderContextMenuTrigger(from trigger: BTTJSONTrigger) -> FinderContextMenuTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              finderContextMenuGestureMap[trigger.triggerType] != nil else { return nil }
        return FinderContextMenuTrigger(triggeredUUID: trigger.uuid)
    }

    private static func inputTextTrigger(from trigger: BTTJSONTrigger) -> InputTextTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              inputTextGestureMap[trigger.triggerType] != nil else { return nil }
        return InputTextTrigger()
    }

    private static func logitechCraftCrownTrigger(from trigger: BTTJSONTrigger,
                                                  gesture: GestureKind) -> LogitechCraftCrownTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              trigger.triggerType == 826,
              let phase = logitechCraftCrownPhaseMap[gesture] else { return nil }
        return LogitechCraftCrownTrigger(phase: phase)
    }

    private static func triggerPlugin(from trigger: BTTJSONTrigger) -> TriggerPluginTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              trigger.triggerType == 837 else { return nil }
        return TriggerPluginTrigger(pluginIdentifier: nonEmptyName(trigger.gestureConfig),
                                    pluginVariables: trigger.rawAdditionalData?.pluginVariables ?? [:])
    }

    private static func aiTrigger(from trigger: BTTJSONTrigger) -> AITrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = aiTriggerKindMap[trigger.triggerType] else { return nil }
        return AITrigger(kind: kind, name: nonEmptyName(
            trigger.gestureConfig,
            trigger.additionalConfiguration,
            trigger.description
        ))
    }

    private static func namedTrigger(from trigger: BTTJSONTrigger) -> NamedTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = namedTriggerKindMap[trigger.triggerType] else { return nil }
        return NamedTrigger(kind: kind, name: nonEmptyName(
            trigger.triggerName,
            trigger.gestureConfig,
            trigger.additionalConfiguration,
            trigger.description
        ))
    }

    private static func menuBarIconTrigger(from trigger: BTTJSONTrigger) -> MenuBarIconTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let kind = menuBarIconKindMap[trigger.triggerType] else { return nil }
        return MenuBarIconTrigger(kind: kind,
                                  name: nonEmptyName(trigger.triggerName, trigger.gestureConfig, trigger.description),
                                  sfSymbolName: nonEmptyName(trigger.triggerConfig?.sfSymbolName))
    }

    private static func surfaceItemTrigger(from trigger: BTTJSONTrigger) -> SurfaceItemTrigger? {
        switch trigger.triggerClass {
        case "BTTTriggerTypeTouchBar":
            guard touchBarGestureMap[trigger.triggerType] == .touchBarItem else { return nil }
            return SurfaceItemTrigger(surface: .touchBar,
                                      uuid: trigger.uuid,
                                      name: nonEmptyName(trigger.touchBarButtonName, trigger.triggerName, trigger.gestureConfig, trigger.description))
        case "BTTTriggerTypeNotchBar":
            guard notchBarGestureMap[trigger.triggerType] != nil else { return nil }
            return SurfaceItemTrigger(surface: .notchBar,
                                      uuid: trigger.uuid,
                                      name: nonEmptyName(trigger.touchBarButtonName, trigger.triggerName, trigger.gestureConfig, trigger.description))
        case "BTTTriggerTypeFloatingMenu":
            guard floatingMenuGestureMap[trigger.triggerType] != nil else { return nil }
            return SurfaceItemTrigger(surface: .floatingMenu,
                                      uuid: trigger.uuid,
                                      name: nonEmptyName(trigger.triggerName, trigger.gestureConfig, trigger.description))
        default:
            return nil
        }
    }

    private static func streamDeckTrigger(from trigger: BTTJSONTrigger,
                                          gesture: GestureKind,
                                          actionCategory: Int?) -> StreamDeckTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeStreamDeck",
              streamDeckGestureMap[trigger.triggerType] == gesture else { return nil }
        let config = trigger.triggerConfig
        return StreamDeckTrigger(
            gesture: gesture,
            phase: streamDeckPhase(from: actionCategory),
            uuid: trigger.uuid,
            name: nonEmptyName(trigger.streamDeckButtonName, trigger.triggerName, trigger.gestureConfig, trigger.description),
            deviceSerial: nonEmptyName(config?.streamDeckSerialNumber),
            row: config?.streamDeckUseFixedRowCol == 0 ? nil : config?.streamDeckFixedRow,
            column: config?.streamDeckUseFixedRowCol == 0 ? nil : config?.streamDeckFixedCol
        )
    }

    private static func streamDeckPhase(from actionCategory: Int?) -> StreamDeckPhase {
        switch actionCategory {
        case 2: .longPress
        case 3: .release
        default: .standard
        }
    }

    private static func nonEmptyName(_ values: String?...) -> String? {
        values.lazy.compactMap {
            let trimmed = $0?.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed?.isEmpty == false ? trimmed : nil
        }.first
    }

    private static func powerMode(from value: String?) -> PowerMode {
        switch value {
        case "automatic": .automatic
        case "low-power": .lowPower
        case "high-power": .highPower
        default: .all
        }
    }

    private static func normalizedAppPath(from value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        let path = URL(string: value)?.isFileURL == true ? URL(string: value)?.path : value
        return path.map { URL(fileURLWithPath: $0).standardizedFileURL.path }
    }

    private static func sensorTrigger(from trigger: BTTJSONTrigger) -> SensorTrigger? {
        guard trigger.triggerClass == "BTTTriggerTypeOtherTriggers",
              let metric = sensorMetricMap[trigger.triggerType] else { return nil }
        let threshold = trigger.repeatDelay ?? trigger.repeatRate ?? 0
        let retriggerDelta = trigger.number1 ?? 0
        let triggerOnInitial = trigger.triggerOnDown == 1
        let condition: SensorCondition?
        switch trigger.triggerType {
        case 780, 816, 839, 841, 843:
            condition = .below(threshold, retriggerDelta: retriggerDelta, triggerOnInitial: triggerOnInitial)
        case 781, 817, 838, 840, 842:
            condition = .above(threshold, retriggerDelta: retriggerDelta, triggerOnInitial: triggerOnInitial)
        case 782, 818, 844:
            condition = .abruptChange(abs(threshold))
        case 845...847:
            condition = .impact(sensitivity: threshold == 0 ? 5 : threshold, count: max(Int(trigger.number1 ?? 1), 1))
        default:
            condition = nil
        }
        return condition.map { SensorTrigger(metric: metric, condition: $0) }
    }

    private static func sequenceKeys(from text: String) -> [ShortcutKey] {
        let numbers = text.split(separator: ",").compactMap { keyMap[Int($0.trimmingCharacters(in: .whitespaces)) ?? -1] }
        if !numbers.isEmpty { return numbers }
        return text.lowercased().compactMap { characterKeyMap[$0] }
    }

    private static func remapKey(from text: String) -> ShortcutKey? {
        if let code = Int(text.trimmingCharacters(in: .whitespacesAndNewlines)) {
            return keyMap[code]
        }
        return remapKeyNameMap[text.lowercased().filter { $0.isLetter || $0.isNumber }]
    }

    private static func fourFingerSequence(from text: String?) -> [Int]? {
        guard let text else { return nil }
        let numbers = text.matches(of: /\d+/).compactMap { Int($0.output) }
        guard numbers.count >= 4 else { return nil }
        let sequence = Array(numbers.suffix(4))
        return sequence.allSatisfy { (1...4).contains($0) } ? sequence : nil
    }

    private static func drawingPoints(from encodedPath: String) -> [DrawingPoint]? {
        let classes: [AnyClass] = [NSBezierPath.self, NSArray.self, NSMutableArray.self,
                                   NSNumber.self, NSString.self, NSData.self, NSValue.self]
        guard let data = Data(base64Encoded: encodedPath),
              let path = try? NSKeyedUnarchiver.unarchivedObject(ofClasses: classes, from: data) as? NSBezierPath else {
            return nil
        }
        var points = [DrawingPoint]()
        var buffer = [NSPoint](repeating: .zero, count: 3)
        for index in 0..<path.elementCount {
            switch path.element(at: index, associatedPoints: &buffer) {
            case .moveTo, .lineTo:
                points.append(DrawingPoint(x: Double(buffer[0].x), y: Double(buffer[0].y)))
            case .curveTo, .cubicCurveTo:
                points.append(contentsOf: buffer.map { DrawingPoint(x: Double($0.x), y: Double($0.y)) })
            case .quadraticCurveTo:
                points.append(contentsOf: buffer.prefix(2).map { DrawingPoint(x: Double($0.x), y: Double($0.y)) })
            case .closePath:
                break
            @unknown default:
                break
            }
        }
        return points.count >= 2 ? points : nil
    }

    static func isLegacyTapCandidate(_ rule: GestureRule) -> Bool {
        rule.gesture == gestureMap[107] ||
            (rule.appBundleID == "BT.G" && (100...104).contains { gestureMap[$0] == rule.gesture })
    }

    private static let gestureMap: [Int: GestureKind] = [
        100: .oneFingerTapLeftSide,
        101: .oneFingerTapRightSide,
        102: .oneFingerTapBottom,
        103: .oneFingerTapTop,
        104: .oneFingerTapLeftSideMiddle,
        105: .oneFingerTapRightSideMiddle,
        106: .oneFingerTapUpperLeft,
        107: .oneFingerTapUpperRight,
        108: .oneFingerTapBottomLeft,
        109: .oneFingerTapBottomRight,
        110: .threeFingerTap,
        111: .threeFingerClick,
        116: .fourFingerTap,
        117: .fourFingerClick,
        119: .fiveFingerTap,
        121: .twoFingerPinchIn,
        122: .twoFingerPinchOut,
        123: .fourFingerSwipeUp,
        124: .fourFingerSwipeDown,
        125: .fourFingerSwipeLeft,
        126: .fourFingerSwipeRight,
        128: .fiveFingerSwipeLeft,
        129: .fiveFingerSwipeRight,
        130: .fiveFingerSwipeDown,
        131: .fiveFingerSwipeUp,
        113: .tipTapLeft,
        114: .tipTapRight,
        132: .tipTapLeftTwoFinger,
        133: .tipTapRightTwoFinger,
        136: .tipTapLeftThreeFinger,
        137: .tipTapRightThreeFinger,
        138: .tipTapMiddle,
        139: .threeFingerTapBottom,
        140: .threeFingerTapTop,
        141: .fiveFingerClick,
        142: .tipSwipeLeftFingerDown,
        143: .tipSwipeLeftFingerUp,
        145: .tipSwipeLeftFingerRight,
        146: .tipSwipeLeftFingerLeft,
        147: .triangleSwipeTopLeftCorner,
        148: .triangleSwipeTopRightCorner,
        149: .triangleSwipeBottomLeftCorner,
        150: .triangleSwipeBottomRightCorner,
        151: .fiveFingerTouchMove,
        152: .threeFingerDragging,
        153: .threeFingerClickSwipeLeft,
        154: .threeFingerClickSwipeRight,
        155: .threeFingerClickSwipeUp,
        156: .threeFingerClickSwipeDown,
        157: .cornerClickBottomLeft,
        158: .cornerClickBottomRight,
        159: .twoFingerSwipeLeft,
        160: .twoFingerSwipeRight,
        161: .twoFingerSwipeUp,
        162: .twoFingerSwipeDown,
        163: .threeFingerDoubleTap,
        164: .customTapSequence,
        165: .twoFingerSwipeFromLeftEdge,
        166: .twoFingerSwipeFromRightEdge,
        167: .twoFingerSwipeFromTopEdge,
        168: .twoFingerSwipeFromBottomEdge,
        169: .fourFingerDoubleTap,
        170: .threeFingerForceClick,
        171: .fourFingerForceClick,
        172: .fiveFingerForceClick,
        173: .twoFingerTap,
        174: .twoFingerClick,
        175: .twoFingerForceClick,
        176: .twoFingerClickLeftFingerHarder,
        177: .twoFingerClickRightFingerHarder,
        178: .twoFingerClickBothFingersSame,
        179: .twoFingerDoubleTap,
        180: .twoFingerForceClickLeftFingerHarder,
        181: .twoFingerForceClickRightFingerHarder,
        182: .cornerClickTopLeft,
        183: .cornerClickTopRight,
        184: .cornerForceClickTopLeft,
        185: .cornerForceClickTopRight,
        186: .cornerForceClickBottomLeft,
        187: .cornerForceClickBottomRight,
        188: .threeFingerClickLeftFingerHarder,
        189: .threeFingerClickMiddleFingerHarder,
        190: .threeFingerClickRightFingerHarder,
        191: .threeFingerForceClickLeftFingerHarder,
        192: .threeFingerForceClickMiddleFingerHarder,
        193: .threeFingerForceClickRightFingerHarder,
        194: .fourFingerPinchIn,
        195: .fourFingerPinchOut,
        197: .threeFingerPinchIn,
        198: .threeFingerPinchOut,
        199: .wholeHandTap,
        200: .fiveFingerPinchIn,
        201: .fiveFingerPinchOut,
        203: .singleFingerForceClick,
        204: .threeFingerDrawing,
        205: .fourFingerDrawing,
        206: .fiveFingerDrawing,
        207: .oneFingerTap,
        208: .oneFingerDoubleTap,
        209: .releaseLastFingerAfterOneFinger,
        210: .releaseLastFingerAfterTwoFingers,
        211: .releaseLastFingerAfterThreeFingers,
        212: .releaseLastFingerAfterFourFingers,
        213: .releaseLastFingerAfterFiveFingers,
        214: .releaseLastFinger,
        215: .oneFingerTouchStart,
        216: .twoFingerTouchStart,
        217: .threeFingerTouchStart,
        218: .fourFingerTouchStart,
        219: .fiveFingerTouchStart,
        220: .firstTouchThenRelease,
        221: .oneFingerLongTouch,
        222: .twoFingerLongTouch,
        223: .threeFingerLongTouch,
        224: .fourFingerLongTouch,
        225: .fiveFingerLongTouch,
        226: .oneFingerCircleClockwise,
        227: .oneFingerCircleCounterClockwise,
        228: .oneFingerSwipeUpOnLeftEdge,
        229: .oneFingerSwipeDownOnLeftEdge,
        230: .oneFingerSwipeUpOnRightEdge,
        231: .oneFingerSwipeDownOnRightEdge,
        232: .oneFingerSwipeLeftOnTopEdge,
        233: .oneFingerSwipeRightOnTopEdge,
        234: .oneFingerSwipeLeftOnBottomEdge,
        235: .oneFingerSwipeRightOnBottomEdge,
        236: .twoFingerSwipeUpOnLeftEdge,
        237: .twoFingerSwipeDownOnLeftEdge,
        238: .twoFingerSwipeUpOnRightEdge,
        239: .twoFingerSwipeDownOnRightEdge,
        240: .twoFingerSwipeLeftOnTopEdge,
        241: .twoFingerSwipeRightOnTopEdge,
        242: .twoFingerSwipeLeftOnBottomEdge,
        243: .twoFingerSwipeRightOnBottomEdge,
    ]

    private static let touchpadTriggerClasses = Set([
        "BTTTriggerTypeTouchpadAll",
        "BTTTriggerTypeTouchpadBuiltIn",
        "BTTTriggerTypeTouchpadMagicTrackpad",
        "BTTTriggerTypeTouchpadMagicTrackpad2",
        "BTTTriggerTypeTouchBarTrackpad",
    ])

    private static let normalMouseTriggerClasses = Set([
        "BTTTriggerTypeMouse",
        "BTTTriggerTypeNormalMouse",
    ])

    private static let siriRemoteTriggerClasses = Set([
        "BTTTriggerTypeSiriRemote",
        "BTTTriggerTypeBTTRemote",
    ])

    private static let jsonTrackpadGestureMap: [Int: GestureKind] = gestureMap.merging([
        100: .threeFingerSwipeLeft,
        101: .threeFingerSwipeRight,
        102: .threeFingerSwipeUp,
        103: .threeFingerSwipeDown,
        104: .threeFingerTap,
        105: .fourFingerSwipeLeft,
        106: .fourFingerSwipeRight,
        107: .fourFingerSwipeDown,
        108: .fourFingerSwipeUp,
        110: .fourFingerTap,
        111: .fiveFingerTap,
        112: .threeFingerClick,
        113: .tipTapLeft,
        114: .tipTapRight,
        115: .twoFingerPinchIn,
        116: .twoFingerPinchOut,
        117: .rotateLeft,
        118: .rotateRight,
        121: .fourFingerClick,
        122: .oneFingerTapUpperLeft,
        123: .oneFingerTapUpperRight,
        124: .oneFingerTapTop,
        125: .oneFingerTapBottomLeft,
        126: .oneFingerTapBottomRight,
        127: .oneFingerTapBottom,
        134: .oneFingerTapLeftSideMiddle,
        135: .oneFingerTapRightSideMiddle
    ]) { _, json in json }

    private static let jsonTrackpadScrollTypes: Set<Int> = [119, 120]

    private static let legacyDescriptionPreferredTrackpadIDs: Set<Int> = [110, 111, 181, 182]

    private static let jsonTrackpadDescriptionMap: [String: GestureKind] = Dictionary(
        uniqueKeysWithValues: GestureKind.allCases.map { ($0.displayName, $0) }
    ).merging([
        "Release Last Finger Regardless of How Many Were Touching Before": .releaseLastFinger,
        "Release Last Finger After Previous Touch With 1 Finger": .releaseLastFingerAfterOneFinger,
        "Release Last Finger After Previous Touch With 2 Fingers": .releaseLastFingerAfterTwoFingers,
        "Release Last Finger After Previous Touch With 3 Fingers": .releaseLastFingerAfterThreeFingers,
        "Release Last Finger After Previous Touch With 4 Fingers": .releaseLastFingerAfterFourFingers,
        "Release Last Finger After Previous Touch With 5 Fingers": .releaseLastFingerAfterFiveFingers,
        "1 Finger Double Tap": .oneFingerDoubleTap,
        "TipTap Left (1 Finger Fix)": .tipTapLeft,
        "TipTap Right (1 Finger Fix)": .tipTapRight,
        "TipTap Left (2 Fingers Fix)": .tipTapLeftTwoFinger,
        "TipTap Right (2 Fingers Fix)": .tipTapRightTwoFinger,
        "TipTap Middle (2 Fingers Fix)": .tipTapMiddle,
        "TipTap Left (3 Fingers Fix)": .tipTapLeftThreeFinger,
        "TipTap Right (3 Fingers Fix)": .tipTapRightThreeFinger,
        "TipTap Left (4 Fingers Fix)": .tipTapLeftFourFinger,
        "TipTap Right (4 Fingers Fix)": .tipTapRightFourFinger,
        "TipSwipe Left Finger Down (2 Fingers Fix)": .tipSwipeLeftFingerDown,
        "TipSwipe Left Finger Up (2 Fingers Fix)": .tipSwipeLeftFingerUp,
        "TipSwipe Left Finger Right (2 Fingers Fix)": .tipSwipeLeftFingerRight,
        "TipSwipe Left Finger Left (2 Fingers Fix)": .tipSwipeLeftFingerLeft,
        "1 Finger Swipe Up on Left Edge (Continuous)": .oneFingerSwipeUpOnLeftEdge,
        "1 Finger Swipe Down on Left Edge (Continuous)": .oneFingerSwipeDownOnLeftEdge,
        "1 Finger Swipe Up on Right Edge (Continuous)": .oneFingerSwipeUpOnRightEdge,
        "1 Finger Swipe Down on Right Edge (Continuous)": .oneFingerSwipeDownOnRightEdge,
        "1 Finger Swipe Left on Top Edge (Continuous)": .oneFingerSwipeLeftOnTopEdge,
        "1 Finger Swipe Right on Top Edge (Continuous)": .oneFingerSwipeRightOnTopEdge,
        "1 Finger Swipe Left on Bottom Edge (Continuous)": .oneFingerSwipeLeftOnBottomEdge,
        "1 Finger Swipe Right on Bottom Edge (Continuous)": .oneFingerSwipeRightOnBottomEdge,
        "2 Finger Swipe Up on Left Edge (Continuous)": .twoFingerSwipeUpOnLeftEdge,
        "2 Finger Swipe Down on Left Edge (Continuous)": .twoFingerSwipeDownOnLeftEdge,
        "2 Finger Swipe Up on Right Edge (Continuous)": .twoFingerSwipeUpOnRightEdge,
        "2 Finger Swipe Down on Right Edge (Continuous)": .twoFingerSwipeDownOnRightEdge,
        "2 Finger Swipe Left on Top Edge (Continuous)": .twoFingerSwipeLeftOnTopEdge,
        "2 Finger Swipe Right on Top Edge (Continuous)": .twoFingerSwipeRightOnTopEdge,
        "2 Finger Swipe Left on Bottom Edge (Continuous)": .twoFingerSwipeLeftOnBottomEdge,
        "2 Finger Swipe Right on Bottom Edge (Continuous)": .twoFingerSwipeRightOnBottomEdge,
        "3 Finger Click & Hold": .threeFingerClickHold,
        "4 Finger Double Tap": .fourFingerDoubleTap,
        "4 Finger Click & Hold": .fourFingerClickHold,
        "2 Finger Force Click (Right Finger Harder)": .twoFingerForceClickRightFingerHarder,
        "Corner Click Top Left": .cornerClickTopLeft,
        "Custom Tap Sequence (4 Fingers)": .customTapSequence,
        "First Touch With 5 Fingers, Then Release 2 Fingers": .firstTouchThenRelease,
        "Rotate Left": .rotateLeft,
        "Rotate Right": .rotateRight,
    ]) { _, explicit in explicit }

    private static let jsonMagicMouseGestureMap: [Int: GestureKind] = [
        1: .oneFingerTap,
        2: .magicMouseOneFingerTapLeft,
        3: .magicMouseOneFingerTapRight,
        4: .twoFingerTap,
        5: .twoFingerSwipeLeft,
        6: .twoFingerSwipeRight,
        7: .twoFingerSwipeUp,
        8: .twoFingerSwipeDown,
        9: .threeFingerTap,
        10: .threeFingerSwipeLeft,
        11: .threeFingerSwipeRight,
        12: .threeFingerSwipeDown,
        13: .threeFingerSwipeUp,
        14: .twoFingerPinchIn,
        15: .twoFingerPinchOut,
        16: .tipTapLeft,
        17: .tipTapRight,
        18: .magicMouseScrollUp,
        19: .magicMouseScrollDown,
        20: .twoFingerClick,
        21: .threeFingerClick,
        23: .magicMouseOneFingerMiddleClick,
        24: .magicMouseOneFingerTapMiddle,
        25: .fourFingerClick,
        26: .fourFingerSwipeDown,
        27: .fourFingerSwipeUp,
        28: .fourFingerSwipeLeft,
        29: .fourFingerSwipeRight,
        30: .tipTapLeftTwoFinger,
        31: .tipTapRightTwoFinger,
        32: .magicMouseOneFingerTapAboveApple,
        33: .oneFingerSwipeDown,
        34: .oneFingerSwipeUp,
        35: .oneFingerSwipeLeft,
        36: .oneFingerSwipeRight,
        37: .tipTapMiddle,
        41: .tipSwipeLeftFingerDown,
        42: .tipSwipeLeftFingerUp,
        38: .magicMouseTwoFingerTouchTop,
        39: .magicMouseThreeFingerTouchTop,
        40: .magicMouseOneFingerTouchTop,
        44: .twoFingerDoubleTap,
        45: .threeFingerDoubleTap,
        46: .releaseLastFinger,
        47: .releaseLastFingerAfterOneFinger,
        48: .releaseLastFingerAfterTwoFingers,
        49: .releaseLastFingerAfterThreeFingers,
        50: .releaseLastFingerAfterFourFingers,
        51: .releaseLastFingerAfterFiveFingers,
        52: .oneFingerTouchStart,
        53: .twoFingerTouchStart,
        54: .threeFingerTouchStart,
        55: .fourFingerTouchStart,
        56: .fiveFingerTouchStart,
        57: .oneFingerLongTouch,
        58: .twoFingerLongTouch,
        59: .threeFingerLongTouch,
        60: .fourFingerLongTouch,
        61: .fiveFingerLongTouch,
        62: .oneFingerCircleClockwise,
        63: .oneFingerCircleCounterClockwise,
    ]

    private static let magicMouseDescriptionPreferredIDs = Set(52...63)

    private static let jsonMagicMouseDescriptionMap: [String: GestureKind] = Dictionary(
        uniqueKeysWithValues: GestureKind.allCases.map { ($0.displayName, $0) }
    ).merging([
        "Release Last Finger Regardless of How Many Were Touching Before": .releaseLastFinger,
        "Release Last Finger After Previous Touch With 1 Finger": .releaseLastFingerAfterOneFinger,
        "Release Last Finger After Previous Touch With 2 Fingers": .releaseLastFingerAfterTwoFingers,
        "Release Last Finger After Previous Touch With 3 Fingers": .releaseLastFingerAfterThreeFingers,
        "Release Last Finger After Previous Touch With 4 Fingers": .releaseLastFingerAfterFourFingers,
        "Release Last Finger After Previous Touch With 5 Fingers": .releaseLastFingerAfterFiveFingers,
        "1 Finger Touch Start": .oneFingerTouchStart,
        "2 Finger Touch Start": .twoFingerTouchStart,
        "3 Finger Touch Start": .threeFingerTouchStart,
        "4 Finger Touch Start": .fourFingerTouchStart,
        "5 Finger Touch Start": .fiveFingerTouchStart,
        "1 Finger Long Touch": .oneFingerLongTouch,
        "2 Finger Long Touch": .twoFingerLongTouch,
        "3 Finger Long Touch": .threeFingerLongTouch,
        "4 Finger Long Touch": .fourFingerLongTouch,
        "5 Finger Long Touch": .fiveFingerLongTouch,
        "1 Finger Circle Clockwise": .oneFingerCircleClockwise,
        "1 Finger Circle Counter-Clockwise": .oneFingerCircleCounterClockwise,
        "1 Finger Tap Left": .magicMouseOneFingerTapLeft,
        "1 Finger Tap Right": .magicMouseOneFingerTapRight,
        "1 Finger Middle Click": .magicMouseOneFingerMiddleClick,
        "1 Finger Tap Middle": .magicMouseOneFingerTapMiddle,
        "1 Finger Tap Above Apple": .magicMouseOneFingerTapAboveApple,
        "Scroll Up": .magicMouseScrollUp,
        "Scroll Down": .magicMouseScrollDown,
        "2 Finger Double-Tap": .twoFingerDoubleTap,
        "3 Finger Double-Tap": .threeFingerDoubleTap,
        "Pinch In": .twoFingerPinchIn,
        "Pinch Out": .twoFingerPinchOut,
        "TipTap Left (1 Finger Fix)": .tipTapLeft,
        "TipTap Right (1 Finger Fix)": .tipTapRight,
        "TipTap Left (2 Fingers Fix)": .tipTapLeftTwoFinger,
        "TipTap Middle (2 Fingers Fix)": .tipTapMiddle,
        "TipTap Right (2 Fingers Fix)": .tipTapRightTwoFinger,
        "TipSwipe Left Finger Up": .tipSwipeLeftFingerUp,
        "TipSwipe Left Finger Down": .tipSwipeLeftFingerDown,
        "1 Finger Touch Top": .magicMouseOneFingerTouchTop,
        "2 Finger Touch Top": .magicMouseTwoFingerTouchTop,
        "3 Finger Touch Top": .magicMouseThreeFingerTouchTop,
    ]) { _, explicit in explicit }

    private static let normalMouseGestureMap: [Int: GestureKind] = [
        996: .normalMouseScrollDown,
        997: .normalMouseScrollUp,
        998: .normalMouseScrollLeft,
        999: .normalMouseScrollRight,
    ]

    private static func normalMouseGesture(from type: Int) -> GestureKind? {
        normalMouseGestureMap[type] ?? normalMouseButton(type)?.gesture
    }

    private static func normalMouseFirstScrollGesture(from type: Int) -> GestureKind? {
        switch normalMouseGestureMap[type] {
        case .normalMouseScrollDown: .normalMouseFirstScrollDown
        case .normalMouseScrollUp: .normalMouseFirstScrollUp
        case .normalMouseScrollLeft: .normalMouseFirstScrollLeft
        case .normalMouseScrollRight: .normalMouseFirstScrollRight
        default: nil
        }
    }

    private static func normalMouseFirstScrollGesture(from gesture: GestureKind) -> GestureKind? {
        switch gesture {
        case .normalMouseScrollDown: .normalMouseFirstScrollDown
        case .normalMouseScrollUp: .normalMouseFirstScrollUp
        case .normalMouseScrollLeft: .normalMouseFirstScrollLeft
        case .normalMouseScrollRight: .normalMouseFirstScrollRight
        default: nil
        }
    }

    private static func normalMouseScrollButtonCombo(from trigger: BTTJSONTrigger) -> (gesture: GestureKind, button: Int)? {
        for description in [trigger.descriptionReadOnly, trigger.description].compactMap(\.self) {
            let parts = description.components(separatedBy: " + ")
            guard parts.count == 2,
                  let direction = parts[0].split(separator: " ").last,
                  let button = normalMouseButtonNumber(from: parts[1]) else { continue }
            let gesture: GestureKind? = switch direction {
            case "Down": .normalMouseScrollDown
            case "Up": .normalMouseScrollUp
            case "Left": .normalMouseScrollLeft
            case "Right": .normalMouseScrollRight
            default: nil
            }
            if let gesture { return (gesture, button) }
        }
        return nil
    }

    private static func normalMouseButtonCombo(from trigger: BTTJSONTrigger) -> [Int]? {
        for description in [trigger.descriptionReadOnly, trigger.description].compactMap(\.self) {
            let buttons = description.components(separatedBy: " + ").compactMap(normalMouseButtonNumber)
            if buttons.count >= 2 { return buttons.sorted() }
        }
        return nil
    }

    private static func normalMouseButtonNumber(from name: String) -> Int? {
        if ["Leftclick", "Left Click", "Left Mouse Button"].contains(name) { return 0 }
        if ["Rightclick", "Right Click", "Right Mouse Button"].contains(name) { return 1 }
        if ["Middle Mouse Button", "Middle Click", "Middleclick"].contains(name) { return 2 }
        if name.hasPrefix("Button ") { return Int(name.dropFirst("Button ".count)) }
        return nil
    }

    private static func normalMouseCategorizedGesture(from category: Int?) -> GestureKind? {
        switch category {
        case 2: .normalMouseLongPress
        case 3: .normalMouseButtonRelease
        case 21: .normalMouseDragDown
        case 22: .normalMouseDragUp
        case 23: .normalMouseDragLeft
        case 24: .normalMouseDragRight
        case 25: .normalMouseDragDownContinuous
        case 26: .normalMouseDragUpContinuous
        case 27: .normalMouseDragLeftContinuous
        case 28: .normalMouseDragRightContinuous
        case 31: .normalMouseButtonRelease
        case 32: .normalMouseButtonQuickRelease
        case 33: .normalMouseButtonReleaseAfterLongPress
        default: nil
        }
    }

    private static func normalMouseButton(_ type: Int) -> (gesture: GestureKind, button: Int)? {
        let bases: [(Int, GestureKind)] = [
            (1000, .normalMouseClick),
            (1100, .normalMouseDoubleClick),
            (1200, .normalMouseTripleClick),
            (1300, .normalMouseQuadrupleClick),
        ]
        for (base, gesture) in bases where (base..<(base + 24)).contains(type) {
            return (gesture, type - base)
        }
        return nil
    }

    private static func touchTimedGesture(for gesture: GestureKind, actionCategory: Int?) -> GestureKind? {
        switch (actionCategory, fingerCount(for: gesture)) {
        case (2, 1): .oneFingerLongTouch
        case (2, 2): .twoFingerLongTouch
        case (2, 3): .threeFingerLongTouch
        case (2, 4): .fourFingerLongTouch
        case (2, 5): .fiveFingerLongTouch
        case (3, 1): .releaseLastFingerAfterOneFinger
        case (3, 2): .releaseLastFingerAfterTwoFingers
        case (3, 3): .releaseLastFingerAfterThreeFingers
        case (3, 4): .releaseLastFingerAfterFourFingers
        case (3, 5): .releaseLastFingerAfterFiveFingers
        default: nil
        }
    }

    private static func fingerCount(for gesture: GestureKind) -> Int? {
        switch gesture {
        case .oneFingerTouchStart, .oneFingerLongTouch, .oneFingerTap, .oneFingerDoubleTap,
             .oneFingerSwipeLeft, .oneFingerSwipeRight, .oneFingerSwipeUp, .oneFingerSwipeDown,
             .oneFingerCircleClockwise, .oneFingerCircleCounterClockwise,
             .singleFingerForceClick, .magicMouseOneFingerTouchTop,
             .magicMouseOneFingerTapLeft, .magicMouseOneFingerTapRight,
             .magicMouseOneFingerMiddleClick, .magicMouseOneFingerTapMiddle,
             .magicMouseOneFingerTapAboveApple:
            1
        case .twoFingerTouchStart, .twoFingerLongTouch, .twoFingerTap, .twoFingerDoubleTap,
             .twoFingerClick, .twoFingerForceClick, .twoFingerClickLeftFingerHarder,
             .twoFingerClickRightFingerHarder, .twoFingerClickBothFingersSame,
             .twoFingerForceClickLeftFingerHarder, .twoFingerForceClickRightFingerHarder,
             .twoFingerSwipeLeft, .twoFingerSwipeRight, .twoFingerSwipeUp, .twoFingerSwipeDown,
             .twoFingerSwipeFromLeftEdge, .twoFingerSwipeFromRightEdge,
             .twoFingerSwipeFromTopEdge, .twoFingerSwipeFromBottomEdge,
             .twoFingerPinchIn, .twoFingerPinchOut, .magicMouseTwoFingerTouchTop:
            2
        case .threeFingerTouchStart, .threeFingerLongTouch, .threeFingerTap,
             .threeFingerTapTop, .threeFingerTapBottom, .threeFingerDoubleTap,
             .threeFingerClick, .threeFingerClickHold, .threeFingerForceClick,
             .threeFingerClickLeftFingerHarder, .threeFingerClickMiddleFingerHarder,
             .threeFingerClickRightFingerHarder, .threeFingerForceClickLeftFingerHarder,
             .threeFingerForceClickMiddleFingerHarder, .threeFingerForceClickRightFingerHarder,
             .threeFingerPinchIn, .threeFingerPinchOut, .threeFingerDragging,
             .threeFingerSwipeDown, .threeFingerSwipeLeft, .threeFingerSwipeRight,
             .threeFingerSwipeUp, .threeFingerDrawing, .magicMouseThreeFingerTouchTop:
            3
        case .fourFingerTouchStart, .fourFingerLongTouch, .fourFingerTap,
             .fourFingerDoubleTap, .fourFingerClick, .fourFingerClickHold,
             .fourFingerForceClick, .fourFingerSwipeUp, .fourFingerSwipeDown,
             .fourFingerSwipeLeft, .fourFingerSwipeRight, .fourFingerPinchIn,
             .fourFingerPinchOut, .fourFingerDrawing, .customTapSequence,
             .tipTapLeftFourFinger, .tipTapRightFourFinger:
            4
        case .fiveFingerTouchStart, .fiveFingerLongTouch, .fiveFingerTap,
             .fiveFingerClick, .fiveFingerForceClick, .fiveFingerSwipeLeft,
             .fiveFingerSwipeRight, .fiveFingerSwipeDown, .fiveFingerSwipeUp,
             .fiveFingerPinchIn, .fiveFingerPinchOut, .fiveFingerTouchMove,
             .fiveFingerDrawing:
            5
        default:
            nil
        }
    }

    private static let touchBarGestureMap: [Int: GestureKind] = [
        629: .touchBarItem,
        630: .touchBarItem,
        631: .touchBarItem,
        632: .touchBarItem,
        633: .touchBarItem,
        635: .touchBarItem,
        636: .touchBarItem,
        637: .touchBarItem,
        638: .touchBarItem,
        639: .touchBarItem,
        640: .touchBarItem,
        642: .touchBarItem,
        650: .touchBarItem,
        651: .touchBarItem,
        652: .touchBarItem,
        653: .touchBarItem,
        656: .touchBarItem,
        657: .touchBarItem,
        658: .touchBarItem,
        659: .touchBarItem,
        668: .touchBarItem,
        690: .touchBarItem,
        676: .touchBarOneFingerSwipeLeft,
        677: .touchBarOneFingerSwipeRight,
        644: .touchBarTwoFingerSwipeLeft,
        645: .touchBarTwoFingerSwipeRight,
        646: .touchBarThreeFingerSwipeLeft,
        647: .touchBarThreeFingerSwipeRight,
        648: .touchBarFourFingerSwipeLeft,
        649: .touchBarFourFingerSwipeRight,
    ]

    private static let streamDeckGestureMap: [Int: GestureKind] = [
        719: .streamDeckButton,
        720: .streamDeckButton,
        721: .streamDeckButton,
        722: .streamDeckButton,
        723: .streamDeckButton,
        724: .streamDeckButton,
        725: .streamDeckButton,
        726: .streamDeckButton,
        727: .streamDeckButton,
        728: .streamDeckButton,
        729: .streamDeckButton,
        730: .streamDeckButton,
        731: .streamDeckButton,
        732: .streamDeckButton,
        735: .streamDeckButton,
        790: .streamDeckButton,
        744: .streamDeckTouchLCD,
        745: .streamDeckDial1RotateLeft,
        746: .streamDeckDial2RotateLeft,
        747: .streamDeckDial3RotateLeft,
        748: .streamDeckDial4RotateLeft,
        749: .streamDeckDial1RotateRight,
        750: .streamDeckDial2RotateRight,
        751: .streamDeckDial3RotateRight,
        752: .streamDeckDial4RotateRight,
        753: .streamDeckDial1Press,
        754: .streamDeckDial2Press,
        755: .streamDeckDial3Press,
        756: .streamDeckDial4Press,
        757: .streamDeckDial1DoublePress,
        758: .streamDeckDial2DoublePress,
        759: .streamDeckDial3DoublePress,
        760: .streamDeckDial4DoublePress,
        761: .streamDeckDockSwipeToLeftHalf,
        762: .streamDeckDockSwipeToRightHalf,
    ]

    private static let genericDeviceGestureMap: [Int: GestureKind] = [
        763: .genericDeviceAnalyzer,
        764: .genericDeviceTrigger,
        765: .genericDeviceCommand,
    ]

    private static let notchBarGestureMap = Dictionary(
        uniqueKeysWithValues: [696, 697, 698, 699, 700, 701, 702, 703, 704, 708, 709, 710, 711, 712, 713, 714, 715, 741, 742, 743]
            .map { ($0, GestureKind.notchBarItem) }
    )

    private static let floatingMenuGestureMap = Dictionary(
        uniqueKeysWithValues: [767, 772, 773, 774, 775, 776, 777, 778, 794, 795, 800, 801, 802, 810, 813, 821, 829, 830, 835, 836]
            .map { ($0, GestureKind.floatingMenuItem) }
    )

    private static let screenPointerGestureMap: [Int: GestureKind] = [
        609: .mouseToTopLeftCorner,
        610: .mouseToTopRightCorner,
        611: .mouseToBottomLeftCorner,
        612: .mouseToBottomRightCorner,
        664: .mouseAwayFromTopLeftCorner,
        665: .mouseAwayFromTopRightCorner,
        666: .mouseAwayFromBottomLeftCorner,
        667: .mouseAwayFromBottomRightCorner,
        768: .mouseToLeftScreenEdge,
        770: .mouseToRightScreenEdge,
        660: .mouseToBottomScreenEdge,
        661: .mouseToTopScreenEdge,
        769: .mouseAwayFromLeftScreenEdge,
        771: .mouseAwayFromRightScreenEdge,
        662: .mouseAwayFromBottomScreenEdge,
        663: .mouseAwayFromTopScreenEdge,
    ]

    private static let screenPointerSpecMap: [GestureKind: (target: ScreenPointerTarget, phase: ScreenPointerPhase)] = [
        .mouseToTopLeftCorner: (.topLeftCorner, .enter),
        .mouseToTopRightCorner: (.topRightCorner, .enter),
        .mouseToBottomLeftCorner: (.bottomLeftCorner, .enter),
        .mouseToBottomRightCorner: (.bottomRightCorner, .enter),
        .mouseAwayFromTopLeftCorner: (.topLeftCorner, .leave),
        .mouseAwayFromTopRightCorner: (.topRightCorner, .leave),
        .mouseAwayFromBottomLeftCorner: (.bottomLeftCorner, .leave),
        .mouseAwayFromBottomRightCorner: (.bottomRightCorner, .leave),
        .mouseToLeftScreenEdge: (.leftEdge, .enter),
        .mouseToRightScreenEdge: (.rightEdge, .enter),
        .mouseToTopScreenEdge: (.topEdge, .enter),
        .mouseToBottomScreenEdge: (.bottomEdge, .enter),
        .mouseAwayFromLeftScreenEdge: (.leftEdge, .leave),
        .mouseAwayFromRightScreenEdge: (.rightEdge, .leave),
        .mouseAwayFromTopScreenEdge: (.topEdge, .leave),
        .mouseAwayFromBottomScreenEdge: (.bottomEdge, .leave),
    ]

    private static let windowPointerGestureMap: [Int: GestureKind] = [
        600: .doubleClickWindowTitlebar,
        613: .doubleClickMacMenubar,
        622: .leftClickRedWindowButton,
        621: .leftClickOrangeWindowButton,
        615: .leftClickGreenWindowButton,
        623: .leftClickFullScreenButton,
        601: .rightClickRedWindowButton,
        602: .rightClickOrangeWindowButton,
        603: .rightClickGreenWindowButton,
        614: .rightClickFullScreenButton,
        626: .otherClickRedWindowButton,
        625: .otherClickOrangeWindowButton,
        628: .otherClickGreenWindowButton,
        627: .otherClickFullScreenButton,
    ]

    private static let windowPointerSpecMap: [GestureKind: (target: WindowPointerTarget, click: WindowPointerClick)] = [
        .doubleClickWindowTitlebar: (.titlebar, .doubleLeft),
        .doubleClickMacMenubar: (.menuBar, .doubleLeft),
        .leftClickRedWindowButton: (.redWindowButton, .left),
        .leftClickOrangeWindowButton: (.orangeWindowButton, .left),
        .leftClickGreenWindowButton: (.greenWindowButton, .left),
        .leftClickFullScreenButton: (.fullScreenButton, .left),
        .rightClickRedWindowButton: (.redWindowButton, .right),
        .rightClickOrangeWindowButton: (.orangeWindowButton, .right),
        .rightClickGreenWindowButton: (.greenWindowButton, .right),
        .rightClickFullScreenButton: (.fullScreenButton, .right),
        .otherClickRedWindowButton: (.redWindowButton, .other),
        .otherClickOrangeWindowButton: (.orangeWindowButton, .other),
        .otherClickGreenWindowButton: (.greenWindowButton, .other),
        .otherClickFullScreenButton: (.fullScreenButton, .other),
    ]

    private static let notchPointerGestureMap: [Int: GestureKind] = [
        691: .clickNotch,
        692: .doubleClickNotch,
        695: .rightClickNotch,
        693: .moveMouseToNotch,
        694: .moveMouseAwayFromNotch,
        705: .moveMouseAwayFromNotchAndMenubar,
    ]

    private static let notchPointerKindMap: [GestureKind: NotchPointerKind] = [
        .clickNotch: .click,
        .doubleClickNotch: .doubleClick,
        .rightClickNotch: .rightClick,
        .moveMouseToNotch: .moveToNotch,
        .moveMouseAwayFromNotch: .moveAwayFromNotch,
        .moveMouseAwayFromNotchAndMenubar: .moveAwayFromNotchAndMenubar,
    ]

    private static let batteryGestureMap: [Int: GestureKind] = [
        706: .batteryBelow,
        707: .batteryAbove,
        798: .batteryConnectedToAC,
        799: .batteryRunningOnBattery,
    ]

    private static let batteryKindMap: [Int: BatteryTriggerKind] = [
        706: .below,
        707: .above,
        798: .connectedToAC,
        799: .runningOnBattery,
    ]

    private static let wifiGestureMap: [Int: GestureKind] = [
        688: .wifiDidConnect,
        689: .wifiDidDisconnect,
    ]

    private static let wifiKindMap: [Int: WiFiTriggerKind] = [
        688: .connected,
        689: .disconnected,
    ]

    private static let applicationEventGestureMap: [Int: GestureKind] = [
        670: .appDidLaunch,
        671: .appDidActivate,
        672: .appDidDeactivate,
        673: .appDidTerminate,
        604: .switchToApplication,
        779: .appDidChange,
        784: .focusedWindowDidChange,
        804: .focusedWindowOrTitleDidChange,
        608: .switchToWindow,
        822: .specificAppDidCreateWindow,
        823: .specificAppDidDestroyWindow,
    ]

    private static let applicationEventKindMap: [Int: ApplicationEventKind] = [
        670: .appDidLaunch,
        671: .appDidActivate,
        672: .appDidDeactivate,
        673: .appDidTerminate,
        604: .switchToApplication,
        779: .appDidChange,
        784: .focusedWindowDidChange,
        804: .focusedWindowOrTitleDidChange,
        608: .switchToWindow,
        822: .specificAppDidCreateWindow,
        823: .specificAppDidDestroyWindow,
    ]

    private static let systemEventGestureMap: [Int: GestureKind] = [
        605: .beforeMacGoesToSleep,
        606: .afterMacWakesFromSleep,
        683: .didCloseLid,
        684: .didOpenLid,
        738: .didLockScreen,
        739: .didUnlockScreen,
        736: .didStartScreenSaver,
        737: .didStopScreenSaver,
        815: .activeSpaceDidChange,
        824: .spotlightDidShow,
        825: .spotlightDidHide,
    ]

    private static let systemEventKindMap: [Int: SystemEventKind] = [
        605: .beforeMacGoesToSleep,
        606: .afterMacWakesFromSleep,
        683: .didCloseLid,
        684: .didOpenLid,
        738: .didLockScreen,
        739: .didUnlockScreen,
        736: .didStartScreenSaver,
        737: .didStopScreenSaver,
        815: .activeSpaceDidChange,
        824: .spotlightDidShow,
        825: .spotlightDidHide,
    ]

    private static let displayGestureMap: [Int: GestureKind] = [
        792: .screenDidConnect,
        793: .screenDidDisconnect,
    ]

    private static let displayKindMap: [Int: DisplayTriggerKind] = [
        792: .connected,
        793: .disconnected,
    ]

    private static let usbDeviceGestureMap: [Int: GestureKind] = [
        785: .usbDeviceDidConnect,
        786: .usbDeviceDidDisconnect,
    ]

    private static let usbDeviceKindMap: [Int: USBDeviceTriggerKind] = [
        785: .connected,
        786: .disconnected,
    ]

    private static let bluetoothDeviceGestureMap: [Int: GestureKind] = [
        787: .bluetoothDeviceDidConnect,
        788: .bluetoothDeviceDidDisconnect,
    ]

    private static let bluetoothDeviceKindMap: [Int: BluetoothDeviceTriggerKind] = [
        787: .connected,
        788: .disconnected,
    ]

    private static let bleProximityGestureMap: [Int: GestureKind] = [
        616: .bluetoothLEDeviceCameClose,
        617: .bluetoothLEDeviceWentAway,
        618: .bluetoothLEDeviceOutOfRange,
        619: .bluetoothLEDeviceInRangeAgain,
    ]

    private static let bleProximityKindMap: [Int: BLEProximityTriggerKind] = [
        616: .comeClose,
        617: .goAway,
        618: .outOfRange,
        619: .inRangeAgain,
    ]

    private static let distributedNotificationGestureMap: [Int: GestureKind] = [
        607: .receivedDistributedNotification,
    ]

    private static let fileChangeGestureMap: [Int: GestureKind] = [
        807: .fileDidChange,
    ]

    private static let inputSourceGestureMap: [Int: GestureKind] = [
        687: .inputSourceChanged,
    ]

    private static let didOpenURLGestureMap: [Int: GestureKind] = [
        682: .didOpenURL,
    ]

    private static let dataTriggerGestureMap: [Int: GestureKind] = [
        806: .textSelectionDidChange,
        783: .clipboardContentsChanged,
        820: .clipboardManagerDidAddItem,
    ]

    private static let dataTriggerKindMap: [Int: DataTriggerKind] = [
        806: .textSelectionDidChange,
        783: .clipboardContentsChanged,
        820: .clipboardManagerDidAddItem,
    ]

    private static let variableTriggerGestureMap: [Int: GestureKind] = [
        789: .variableValueChanged,
        766: .dynamicJSVariable,
    ]

    private static let variableTriggerKindMap: [Int: VariableTriggerKind] = [
        789: .variableValueChanged,
        766: .dynamicJSVariable,
    ]

    private static let audioDeviceGestureMap: [Int: GestureKind] = [
        833: .audioOutputChanged,
        834: .audioInputChanged,
    ]

    private static let audioDeviceKindMap: [Int: AudioDeviceTriggerKind] = [
        833: .outputChanged,
        834: .inputChanged,
    ]

    private static let powerModeGestureMap: [Int: GestureKind] = [
        848: .powerModeDidChange,
    ]

    private static let notificationTriggerGestureMap: [Int: GestureKind] = [
        669: .receivedWorkspaceNotification,
        811: .userNotificationDidShow,
    ]

    private static let notificationTriggerKindMap: [Int: NotificationTriggerKind] = [
        669: .workspaceNotification,
        811: .userNotificationDidShow,
    ]

    private static let scriptConditionGestureMap: [Int: GestureKind] = [
        796: .scriptOutputChanged,
        797: .advancedTriggerConditionChanged,
    ]

    private static let scriptConditionKindMap: [Int: ScriptConditionTriggerKind] = [
        796: .scriptOutputChanged,
        797: .advancedTriggerConditionChanged,
    ]

    private static let dateTimeGestureMap: [Int: GestureKind] = [
        678: .dateTimeBased,
    ]

    private static let machineGestureMap: [Int: GestureKind] = [
        641: .launchOnMachine,
    ]

    private static let conditionalActivationGestureMap: [Int: GestureKind] = [
        654: .conditionalActivationGroupActivated,
        655: .conditionalActivationGroupDeactivated,
    ]

    private static let conditionalActivationKindMap: [Int: ConditionalActivationTriggerKind] = [
        654: .activated,
        655: .deactivated,
    ]

    private static let bttMobileGestureMap: [Int: GestureKind] = [
        808: .bttMobileAppDidConnect,
        809: .bttMobileAppDidDisconnect,
    ]

    private static let bttMobileKindMap: [Int: BTTMobileTriggerKind] = [
        808: .connected,
        809: .disconnected,
    ]

    private static let dockIconGestureMap: [Int: GestureKind] = [
        675: .dockIcon,
    ]

    private static let finderContextMenuGestureMap: [Int: GestureKind] = [
        791: .finderContextMenu,
    ]

    private static let inputTextGestureMap: [Int: GestureKind] = [
        819: .inputTextReceived,
    ]

    private static func logitechCraftCrownGesture(from trigger: BTTJSONTrigger,
                                                  actionCategory: Int?) -> GestureKind? {
        guard trigger.triggerType == 826 else { return nil }
        return switch actionCategory ?? 0 {
        case 0, 44: .logitechCraftCrownTap
        case 40: .logitechCraftCrownRotateLeftSmooth
        case 41: .logitechCraftCrownRotateRightSmooth
        case 42: .logitechCraftCrownRotateLeftRatchet
        case 43: .logitechCraftCrownRotateRightRatchet
        case 45: .logitechCraftCrownPressDown
        case 46: .logitechCraftCrownPressUp
        default: nil
        }
    }

    private static let logitechCraftCrownPhaseMap: [GestureKind: LogitechCraftCrownPhase] = [
        .logitechCraftCrownTap: .tap,
        .logitechCraftCrownPressDown: .pressDown,
        .logitechCraftCrownPressUp: .pressUp,
        .logitechCraftCrownRotateLeftSmooth: .rotateLeftSmooth,
        .logitechCraftCrownRotateRightSmooth: .rotateRightSmooth,
        .logitechCraftCrownRotateLeftRatchet: .rotateLeftRatchet,
        .logitechCraftCrownRotateRightRatchet: .rotateRightRatchet,
    ]

    private static let aiTriggerGestureMap: [Int: GestureKind] = [
        827: .helloAIAssistant,
        828: .scheduledAITrigger,
        831: .helloAICustomSkill,
        832: .helloAIConfigurationAssistant,
        812: .customAIAgent,
        814: .customAIContext,
    ]

    private static let aiTriggerKindMap: [Int: AITriggerKind] = [
        827: .assistant,
        828: .scheduled,
        831: .customSkill,
        832: .configurationAssistant,
        812: .customAgent,
        814: .customContext,
    ]

    private static let namedTriggerGestureMap: [Int: GestureKind] = [
        643: .reusableNamedTrigger,
        849: .launcherSimpleJSONItem,
    ]

    private static let namedTriggerKindMap: [Int: NamedTriggerKind] = [
        643: .reusableNamedTrigger,
        849: .launcherSimpleJSONItem,
    ]

    private static let menuBarIconGestureMap: [Int: GestureKind] = [
        674: .menuBarIcon,
        680: .menuBarIconAppleScript,
        681: .menuBarIconShellScript,
        803: .menuBarIconAlwaysHidden,
    ]

    private static let menuBarIconKindMap: [Int: MenuBarIconTriggerKind] = [
        674: .standard,
        680: .appleScript,
        681: .shellScript,
        803: .alwaysHidden,
    ]

    private static let sensorGestureMap: [Int: GestureKind] = [
        780: .ambientLightBelow,
        781: .ambientLightAbove,
        782: .ambientLightAbruptChange,
        816: .lidAngleBelow,
        817: .lidAngleAbove,
        818: .lidAngleAbruptChange,
        838: .accelerometerXAbove,
        839: .accelerometerXBelow,
        840: .accelerometerYAbove,
        841: .accelerometerYBelow,
        842: .accelerometerZAbove,
        843: .accelerometerZBelow,
        844: .accelerometerShake,
        845: .accelerometerLightTap,
        846: .accelerometerKnock,
        847: .accelerometerHardHit,
    ]

    private static let sensorMetricMap: [Int: String] = [
        780: "ambientLight",
        781: "ambientLight",
        782: "ambientLight",
        816: "lidAngle",
        817: "lidAngle",
        818: "lidAngle",
        838: "accelerometer.x",
        839: "accelerometer.x",
        840: "accelerometer.y",
        841: "accelerometer.y",
        842: "accelerometer.z",
        843: "accelerometer.z",
        844: "accelerometer.magnitude",
        845: "accelerometer.impact",
        846: "accelerometer.impact",
        847: "accelerometer.impact",
    ]

    private static let siriRemoteGestureMap: [Int: GestureKind] = [
        320: .siriRemoteVolumeUp,
        321: .siriRemoteVolumeDown,
        322: .siriRemoteSiri,
        323: .siriRemotePlayPause,
        324: .siriRemoteTVScreen,
        325: .siriRemoteMenu,
        332: .siriRemoteVolumeUpHold,
        333: .siriRemoteVolumeDownHold,
        334: .siriRemoteSiriHold,
        335: .siriRemotePlayPauseHold,
        336: .siriRemoteTVScreenHold,
        337: .siriRemoteMenuHold,
        326: .siriRemoteTouchpadClick,
        338: .siriRemoteTouchpadClickHold,
        327: .siriRemoteTouchpadSwipeLeft,
        328: .siriRemoteTouchpadSwipeRight,
        329: .siriRemoteTouchpadSwipeUp,
        330: .siriRemoteTouchpadSwipeDown,
        331: .siriRemoteTouchpadTap,
        339: .siriRemoteTouchpadClickLeft,
        340: .siriRemoteTouchpadClickRight,
        341: .siriRemoteTouchpadClickTop,
        342: .siriRemoteTouchpadClickBottom,
        343: .siriRemoteTouchpadTapLeft,
        344: .siriRemoteTouchpadTapRight,
        345: .siriRemoteTouchpadTapTop,
        346: .siriRemoteTouchpadTapBottom,
        347: .siriRemoteTouchpadClickHoldLeft,
        348: .siriRemoteTouchpadClickHoldRight,
        349: .siriRemoteTouchpadClickHoldTop,
        350: .siriRemoteTouchpadClickHoldBottom,
        351: .siriRemoteButtonLeft,
        352: .siriRemoteButtonRight,
        353: .siriRemoteButtonUp,
        354: .siriRemoteButtonDown,
        355: .siriRemotePower,
        356: .siriRemoteButtonLeftHold,
        357: .siriRemoteButtonRightHold,
        358: .siriRemoteButtonUpHold,
        359: .siriRemoteButtonDownHold,
        360: .siriRemotePowerHold,
        361: .siriRemoteMute,
        362: .siriRemoteMuteHold,
    ]

    private static func siriRemoteTimedGesture(for gesture: GestureKind, actionCategory: Int?) -> GestureKind? {
        switch (actionCategory, gesture) {
        case (2, .siriRemoteVolumeUp): .siriRemoteVolumeUpHold
        case (2, .siriRemoteVolumeDown): .siriRemoteVolumeDownHold
        case (2, .siriRemoteSiri): .siriRemoteSiriHold
        case (2, .siriRemotePlayPause): .siriRemotePlayPauseHold
        case (2, .siriRemoteTVScreen): .siriRemoteTVScreenHold
        case (2, .siriRemoteMenu): .siriRemoteMenuHold
        case (2, .siriRemoteTouchpadClick): .siriRemoteTouchpadClickHold
        case (2, .siriRemoteTouchpadClickLeft): .siriRemoteTouchpadClickHoldLeft
        case (2, .siriRemoteTouchpadClickRight): .siriRemoteTouchpadClickHoldRight
        case (2, .siriRemoteTouchpadClickTop): .siriRemoteTouchpadClickHoldTop
        case (2, .siriRemoteTouchpadClickBottom): .siriRemoteTouchpadClickHoldBottom
        case (2, .siriRemoteButtonLeft): .siriRemoteButtonLeftHold
        case (2, .siriRemoteButtonRight): .siriRemoteButtonRightHold
        case (2, .siriRemoteButtonUp): .siriRemoteButtonUpHold
        case (2, .siriRemoteButtonDown): .siriRemoteButtonDownHold
        case (2, .siriRemotePower): .siriRemotePowerHold
        case (2, .siriRemoteMute): .siriRemoteMuteHold
        case (3, _): siriRemoteReleaseGestureMap[gesture]
        default: nil
        }
    }

    private static let siriRemoteReleaseGestureMap: [GestureKind: GestureKind] = [
        .siriRemoteVolumeUp: .siriRemoteVolumeUpRelease,
        .siriRemoteVolumeDown: .siriRemoteVolumeDownRelease,
        .siriRemoteSiri: .siriRemoteSiriRelease,
        .siriRemotePlayPause: .siriRemotePlayPauseRelease,
        .siriRemoteTVScreen: .siriRemoteTVScreenRelease,
        .siriRemoteMenu: .siriRemoteMenuRelease,
        .siriRemoteTouchpadClick: .siriRemoteTouchpadClickRelease,
        .siriRemoteTouchpadSwipeLeft: .siriRemoteTouchpadSwipeLeftRelease,
        .siriRemoteTouchpadSwipeRight: .siriRemoteTouchpadSwipeRightRelease,
        .siriRemoteTouchpadSwipeUp: .siriRemoteTouchpadSwipeUpRelease,
        .siriRemoteTouchpadSwipeDown: .siriRemoteTouchpadSwipeDownRelease,
        .siriRemoteTouchpadTap: .siriRemoteTouchpadTapRelease,
        .siriRemoteTouchpadClickLeft: .siriRemoteTouchpadClickLeftRelease,
        .siriRemoteTouchpadClickRight: .siriRemoteTouchpadClickRightRelease,
        .siriRemoteTouchpadClickTop: .siriRemoteTouchpadClickTopRelease,
        .siriRemoteTouchpadClickBottom: .siriRemoteTouchpadClickBottomRelease,
        .siriRemoteTouchpadTapLeft: .siriRemoteTouchpadTapLeftRelease,
        .siriRemoteTouchpadTapRight: .siriRemoteTouchpadTapRightRelease,
        .siriRemoteTouchpadTapTop: .siriRemoteTouchpadTapTopRelease,
        .siriRemoteTouchpadTapBottom: .siriRemoteTouchpadTapBottomRelease,
        .siriRemoteButtonLeft: .siriRemoteButtonLeftRelease,
        .siriRemoteButtonRight: .siriRemoteButtonRightRelease,
        .siriRemoteButtonUp: .siriRemoteButtonUpRelease,
        .siriRemoteButtonDown: .siriRemoteButtonDownRelease,
        .siriRemotePower: .siriRemotePowerRelease,
        .siriRemoteMute: .siriRemoteMuteRelease,
    ]

    private static let keyMap = Dictionary(
        uniqueKeysWithValues: ShortcutKey.allCases.map {
            (Int($0.keyCode), $0)
        })

    private static let characterKeyMap: [Character: ShortcutKey] = [
        "a": .keyA, "b": .keyB, "c": .keyC, "d": .keyD, "e": .keyE, "f": .keyF,
        "g": .keyG, "h": .keyH, "i": .keyI, "j": .keyJ, "k": .keyK, "l": .keyL,
        "m": .keyM, "n": .keyN, "o": .keyO, "p": .keyP, "q": .keyQ, "r": .keyR,
        "s": .keyS, "t": .keyT, "u": .keyU, "v": .keyV, "w": .keyW, "x": .keyX,
        "y": .keyY, "z": .keyZ, "0": .digit0, "1": .digit1, "2": .digit2,
        "3": .digit3, "4": .digit4, "5": .digit5, "6": .digit6, "7": .digit7,
        "8": .digit8, "9": .digit9, " ": .space,
    ]

    private static let remapKeyNameMap: [String: ShortcutKey] = {
        var map = [String: ShortcutKey]()
        for key in ShortcutKey.allCases {
            let name = key.displayName.lowercased().filter { $0.isLetter || $0.isNumber }
            if !name.isEmpty { map[name] = key }
        }
        return map.merging([
        "rightshift": .rightShift,
        "rightoption": .rightOption,
        "rightalt": .rightOption,
        "rightcommand": .rightCommand,
        "rightcmd": .rightCommand,
        "rightcontrol": .rightControl,
        "rightctrl": .rightControl,
        "forwarddelete": .forwardDelete,
        "deleteforward": .forwardDelete,
        "return": .return,
        "enter": .return,
        "escape": .escape,
        "esc": .escape,
        "space": .space,
        "tab": .tab,
        ]) { _, explicit in explicit }
    }()

    private static func rows(from url: URL) throws -> [BTTGestureRow] {
        var db: OpaquePointer?
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK, let db else {
            sqlite3_close(db)
            throw AppStateError.databaseUnavailable
        }
        defer { sqlite3_close(db) }

        guard let gestureEntity = gestureEntityID(in: db),
              let gestureRelationColumn = gestureRelationColumn(in: db) else {
            throw AppStateError.databaseUnavailable
        }
        let columns = try tableColumns("ZBTTBASEENTITY", in: db)
        let modifier = columns.contains("ZMODIFIERKEYS") ? "coalesce(g.ZMODIFIERKEYS, 0)" : "0"
        var extras = ["ZPARENT", "ZBELONGSTOGESTURE"].filter(columns.contains).map {
            "exists(select 1 from ZBTTBASEENTITY c where c.\($0) = g.Z_PK)"
        }
        if columns.contains("ZADDITIONALACTIONSTRING") {
            extras.append("coalesce(g.ZADDITIONALACTIONSTRING, '') <> ''")
        }
        let additional = extras.isEmpty ? "0" : extras.joined(separator: " OR ")
        let sql = """
        select a.ZNAME, a.ZBUNDLEIDENTIFIER, coalesce(g.ZGESTURETYPE, -1), coalesce(g.ZISTOUCHPAD, -1),
               g.ZISENABLED, coalesce(g.ZACTION, -1), coalesce(g.ZSHORTCUT, ''), \(modifier), \(additional)
        from ZBTTBASEENTITY g
        join Z_2APPS_GESTURES rel on rel.\(gestureRelationColumn) = g.Z_PK
        join ZBTTBASEENTITY a on a.Z_PK = rel.Z_2GESTURES
        left join ZBTTBASEENTITY p on p.Z_PK = g.ZBELONGSTOPRESET2
        where g.Z_ENT = ? and coalesce(p.ZACTIVATED, 1) > 0
        order by g.Z_PK, a.Z_PK;
        """
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            throw AppStateError.databaseUnavailable
        }
        defer { sqlite3_finalize(statement) }
        sqlite3_bind_int(statement, 1, Int32(gestureEntity))

        var result: [BTTGestureRow] = []
        while true {
            let status = sqlite3_step(statement)
            if status == SQLITE_DONE { return result }
            guard status == SQLITE_ROW else { throw AppStateError.databaseUnavailable }
            let device = Int(sqlite3_column_int(statement, 3))
            let flags = Int(sqlite3_column_int64(statement, 7))
            result.append(BTTGestureRow(
                appName: string(statement, 0),
                appBundleID: string(statement, 1),
                gestureType: Int(sqlite3_column_int(statement, 2)),
                isTrackpad: device == 1,
                isEnabled: sqlite3_column_int(statement, 4) == 1,
                action: Int(sqlite3_column_int(statement, 5)),
                shortcut: string(statement, 6),
                deviceClass: device,
                modifiers: flags == -1 ? 0 : flags,
                hasAdditionalActions: sqlite3_column_int(statement, 8) != 0
            ))
        }
    }

    private static func tableColumns(_ table: String, in db: OpaquePointer) throws -> Set<String> {
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, "pragma table_info(\(table));", -1, &statement, nil) == SQLITE_OK,
              let statement else { throw AppStateError.databaseUnavailable }
        defer { sqlite3_finalize(statement) }
        var result = Set<String>()
        while true {
            let status = sqlite3_step(statement)
            if status == SQLITE_DONE { return result }
            guard status == SQLITE_ROW else { throw AppStateError.databaseUnavailable }
            result.insert(string(statement, 1))
        }
    }

    private static func gestureEntityID(in db: OpaquePointer) -> Int? {
        let sql = "select Z_ENT from Z_PRIMARYKEY where Z_NAME = 'Gesture' limit 1;"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return nil
        }
        defer { sqlite3_finalize(statement) }
        guard sqlite3_step(statement) == SQLITE_ROW else { return nil }
        return Int(sqlite3_column_int(statement, 0))
    }

    private static func gestureRelationColumn(in db: OpaquePointer) -> String? {
        let sql = "pragma table_info(Z_2APPS_GESTURES);"
        var statement: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &statement, nil) == SQLITE_OK, let statement else {
            return nil
        }
        defer { sqlite3_finalize(statement) }
        while sqlite3_step(statement) == SQLITE_ROW {
            let name = string(statement, 1)
            if name != "Z_2GESTURES",
               name.hasPrefix("Z_"),
               name.hasSuffix("APPS_GESTURES"),
               name.allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }) {
                return name
            }
        }
        return nil
    }

    private static func string(_ statement: OpaquePointer, _ index: Int32) -> String {
        guard let text = sqlite3_column_text(statement, index) else { return "" }
        return String(cString: text)
    }
}

private extension GestureKind {
    var isLongTouch: Bool {
        switch self {
        case .oneFingerLongTouch, .twoFingerLongTouch, .threeFingerLongTouch, .fourFingerLongTouch, .fiveFingerLongTouch:
            true
        default:
            false
        }
    }

    var isCircle: Bool {
        switch self {
        case .oneFingerCircleClockwise, .oneFingerCircleCounterClockwise:
            true
        default:
            false
        }
    }
}

private extension KeyedDecodingContainer {
    func losslessString(forKey key: Key) -> String? {
        if let value = try? decodeIfPresent(String.self, forKey: key) { return value }
        if let value = try? decodeIfPresent(Int.self, forKey: key) { return String(value) }
        if let value = try? decodeIfPresent(Double.self, forKey: key) { return String(value) }
        if let value = try? decodeIfPresent(Bool.self, forKey: key) { return value ? "1" : "0" }
        return nil
    }

    func losslessInt(forKey key: Key) -> Int? {
        losslessString(forKey: key).flatMap(Int.init)
    }

    func firstString(forKeys keys: [Key]) -> String? {
        keys.lazy.compactMap(losslessString).first
    }

    func firstInt(forKeys keys: [Key]) -> Int? {
        keys.lazy.compactMap(losslessInt).first
    }
}

private extension MIDIValueCondition {
    static func btt(_ name: String, value: Int?) -> MIDIValueCondition {
        let value = value ?? 0
        switch name.lowercased().filter(\.isLetter) {
        case "equal", "equals", "eq": return .equal(value)
        case "smallerthan", "lessthan", "less", "lt": return .lessThan(value)
        case "greaterthan", "greater", "gt": return .greaterThan(value)
        case "bysmallerthanpreviousvalue", "decreasedby", "decrease": return .decreasedBy(value)
        case "bygreaterthanpreviousvalue", "increasedby", "increase": return .increasedBy(value)
        case "bydifferentthanpreviousvalue", "changedby", "change": return .changedBy(value)
        default: return .any
        }
    }
}

extension BTTGestureImporter {
    private static let gesturesRequiringTrigger: Set<GestureKind> = {
        let mappings: [[Int: GestureKind]] = [
            batteryGestureMap, wifiGestureMap, applicationEventGestureMap, systemEventGestureMap, displayGestureMap,
            usbDeviceGestureMap, bluetoothDeviceGestureMap, bleProximityGestureMap, distributedNotificationGestureMap,
            fileChangeGestureMap, inputSourceGestureMap, didOpenURLGestureMap, dataTriggerGestureMap, variableTriggerGestureMap,
            audioDeviceGestureMap, powerModeGestureMap, notificationTriggerGestureMap, scriptConditionGestureMap,
            machineGestureMap, conditionalActivationGestureMap, bttMobileGestureMap, dockIconGestureMap,
            finderContextMenuGestureMap, inputTextGestureMap, aiTriggerGestureMap, namedTriggerGestureMap,
            menuBarIconGestureMap, sensorGestureMap, screenPointerGestureMap, windowPointerGestureMap, notchPointerGestureMap,
            streamDeckGestureMap, notchBarGestureMap, floatingMenuGestureMap, genericDeviceGestureMap,
        ]
        var result: Set<GestureKind> = [.midiTrigger, .triggerPlugin, .touchBarItem]
        result.formUnion(logitechCraftCrownPhaseMap.keys)
        for mapping in mappings { result.formUnion(mapping.values) }
        return result
    }()

    // Services subscribe by configuration field, independently of the displayed gesture.
    // Compare the whole value to reject a second, unrelated trigger hidden in the same rule.
    static func matchesConfiguration(_ input: GestureConfiguration?, for gesture: GestureKind) -> Bool {
        let config = input ?? GestureConfiguration()
        func matches<Kind: Equatable>(_ kind: Kind, _ kinds: [Int: Kind], _ gestures: [Int: GestureKind]) -> Bool {
            gestures.contains { $0.value == gesture && kinds[$0.key] == kind }
        }
        switch gesture {
        case .keyboardShortcutTrigger:
            guard let trigger = config.keyboardShortcutTrigger, !trigger.keys.isEmpty else { return false }
            return config == .init(keyboardShortcutTrigger: trigger)
        case .keySequence:
            guard let trigger = config.keySequenceTrigger, !trigger.keys.isEmpty,
                  trigger.deleteTypedCharacters >= 0 else { return false }
            return config == .init(keySequenceTrigger: trigger)
        case .keyRemap:
            return config.keyRemapTrigger != nil && config == .init(keyRemapTrigger: config.keyRemapTrigger)
        case .dateTimeBased:
            guard let timer = config.dateTimeTrigger, config == .init(dateTimeTrigger: timer) else { return false }
            if let interval = timer.repeatInterval { return interval >= 1 && timer == .init(repeatInterval: interval) }
            let fields: [(Set<Int>?, ClosedRange<Int>)] = [
                (timer.year, 1970...9999), (timer.month, 1...12), (timer.day, 1...31), (timer.weekday, 0...6),
                (timer.hour, 0...23), (timer.minute, 0...59), (timer.second, 0...59),
            ]
            return timer != DateTimeTrigger() && fields.allSatisfy { values, range in
                guard let values else { return true }
                return !values.isEmpty && values.allSatisfy(range.contains)
            }
        default:
            break
        }
        if config == GestureConfiguration() { return !gesturesRequiringTrigger.contains(gesture) }
        if let trigger = config.batteryTrigger {
            return config == .init(batteryTrigger: trigger)
                && matches(trigger.kind, batteryKindMap, batteryGestureMap)
        }
        if let trigger = config.wifiTrigger {
            return config == .init(wifiTrigger: trigger)
                && matches(trigger.kind, wifiKindMap, wifiGestureMap)
        }
        if let trigger = config.applicationEventTrigger {
            return config == .init(applicationEventTrigger: trigger)
                && matches(trigger.kind, applicationEventKindMap, applicationEventGestureMap)
        }
        if let trigger = config.systemEventTrigger {
            return config == .init(systemEventTrigger: trigger)
                && matches(trigger.kind, systemEventKindMap, systemEventGestureMap)
        }
        if let trigger = config.displayTrigger {
            return config == .init(displayTrigger: trigger)
                && matches(trigger.kind, displayKindMap, displayGestureMap)
        }
        if let trigger = config.usbDeviceTrigger {
            return config == .init(usbDeviceTrigger: trigger)
                && matches(trigger.kind, usbDeviceKindMap, usbDeviceGestureMap)
        }
        if let trigger = config.bluetoothDeviceTrigger {
            return config == .init(bluetoothDeviceTrigger: trigger)
                && matches(trigger.kind, bluetoothDeviceKindMap, bluetoothDeviceGestureMap)
        }
        if let trigger = config.bleProximityTrigger {
            return config == .init(bleProximityTrigger: trigger)
                && matches(trigger.kind, bleProximityKindMap, bleProximityGestureMap)
        }
        if let trigger = config.dataTrigger {
            return config == .init(dataTrigger: trigger)
                && matches(trigger.kind, dataTriggerKindMap, dataTriggerGestureMap)
        }
        if let trigger = config.variableTrigger {
            return config == .init(variableTrigger: trigger)
                && matches(trigger.kind, variableTriggerKindMap, variableTriggerGestureMap)
        }
        if let trigger = config.audioDeviceTrigger {
            return config == .init(audioDeviceTrigger: trigger)
                && matches(trigger.kind, audioDeviceKindMap, audioDeviceGestureMap)
        }
        if let trigger = config.notificationTrigger {
            return config == .init(notificationTrigger: trigger)
                && matches(trigger.kind, notificationTriggerKindMap, notificationTriggerGestureMap)
        }
        if let trigger = config.scriptConditionTrigger {
            return config == .init(scriptConditionTrigger: trigger)
                && matches(trigger.kind, scriptConditionKindMap, scriptConditionGestureMap)
        }
        if let trigger = config.conditionalActivationTrigger {
            return config == .init(conditionalActivationTrigger: trigger)
                && matches(trigger.kind, conditionalActivationKindMap, conditionalActivationGestureMap)
        }
        if let trigger = config.bttMobileTrigger {
            return config == .init(bttMobileTrigger: trigger)
                && matches(trigger.kind, bttMobileKindMap, bttMobileGestureMap)
        }
        if let trigger = config.aiTrigger {
            return config == .init(aiTrigger: trigger)
                && matches(trigger.kind, aiTriggerKindMap, aiTriggerGestureMap)
        }
        if let trigger = config.namedTrigger {
            return config == .init(namedTrigger: trigger)
                && matches(trigger.kind, namedTriggerKindMap, namedTriggerGestureMap)
        }
        if let trigger = config.menuBarIconTrigger {
            return config == .init(menuBarIconTrigger: trigger)
                && matches(trigger.kind, menuBarIconKindMap, menuBarIconGestureMap)
        }
        if let trigger = config.midiTrigger {
            return gesture == .midiTrigger && config == .init(midiTrigger: trigger)
        }
        if let trigger = config.distributedNotificationTrigger {
            return gesture == .receivedDistributedNotification && config == .init(distributedNotificationTrigger: trigger)
        }
        if let trigger = config.fileChangeTrigger {
            return gesture == .fileDidChange && config == .init(fileChangeTrigger: trigger)
        }
        if let trigger = config.inputSourceTrigger {
            return gesture == .inputSourceChanged && config == .init(inputSourceTrigger: trigger)
        }
        if let trigger = config.didOpenURLTrigger {
            return gesture == .didOpenURL && config == .init(didOpenURLTrigger: trigger)
        }
        if let trigger = config.powerModeTrigger {
            return gesture == .powerModeDidChange && config == .init(powerModeTrigger: trigger)
        }
        if let trigger = config.machineTrigger {
            return gesture == .launchOnMachine && config == .init(machineTrigger: trigger)
        }
        if let trigger = config.dockIconTrigger {
            return gesture == .dockIcon && config == .init(dockIconTrigger: trigger)
        }
        if let trigger = config.finderContextMenuTrigger {
            return gesture == .finderContextMenu && config == .init(finderContextMenuTrigger: trigger)
        }
        if let trigger = config.inputTextTrigger {
            return gesture == .inputTextReceived && config == .init(inputTextTrigger: trigger)
        }
        if let trigger = config.triggerPlugin {
            return gesture == .triggerPlugin && config == .init(triggerPlugin: trigger)
        }
        if let trigger = config.genericDeviceTrigger {
            return genericDeviceGestureMap.values.contains(gesture) && config == .init(genericDeviceTrigger: trigger)
        }
        if let trigger = config.sensorTrigger {
            guard config == .init(sensorTrigger: trigger), matches(trigger.metric, sensorMetricMap, sensorGestureMap)
            else { return false }
            switch trigger.condition {
            case .above: return gesture.rawValue.hasSuffix("Above")
            case .below: return gesture.rawValue.hasSuffix("Below")
            case .abruptChange: return gesture.rawValue.hasSuffix("AbruptChange") || gesture == .accelerometerShake
            case .impact(_, let count): return trigger.metric == "accelerometer.impact" && count > 0
            }
        }
        if let trigger = config.logitechCraftCrownTrigger {
            return logitechCraftCrownPhaseMap[gesture] == trigger.phase && config == .init(logitechCraftCrownTrigger: trigger)
        }
        if let trigger = config.surfaceItemTrigger {
            let expected: GestureKind = switch trigger.surface {
            case .touchBar: .touchBarItem
            case .notchBar: .notchBarItem
            case .floatingMenu: .floatingMenuItem
            }
            return gesture == expected && config == .init(surfaceItemTrigger: trigger)
        }
        if let trigger = config.streamDeckTrigger {
            return streamDeckGestureMap.values.contains(gesture) && trigger.gesture == gesture
                && config == .init(streamDeckTrigger: trigger)
        }
        if let trigger = config.screenPointerTrigger, let spec = screenPointerSpecMap[gesture] {
            return spec.target == trigger.target && spec.phase == trigger.phase && config == .init(screenPointerTrigger: trigger)
        }
        if let trigger = config.windowPointerTrigger, let spec = windowPointerSpecMap[gesture] {
            return spec.target == trigger.target && spec.click == trigger.click && config == .init(windowPointerTrigger: trigger)
        }
        if let trigger = config.notchPointerTrigger {
            return notchPointerKindMap[gesture] == trigger.kind && config == .init(notchPointerTrigger: trigger)
        }
        if gesture.isLongTouch { return config == .init(longTouchDuration: config.longTouchDuration) }
        if gesture.isCircle { return config == .init(circleCompletion: config.circleCompletion) }
        if gesture.rawValue.hasPrefix("normalMouse") {
            return config == .init(mouseButtonNumber: config.mouseButtonNumber, mouseButtonNumbers: config.mouseButtonNumbers)
        }
        switch gesture {
        case .customDrawing:
            return config == .init(drawingName: config.drawingName, drawingPoints: config.drawingPoints,
                                   drawingMinimumScore: config.drawingMinimumScore,
                                   drawingDirectionMatters: config.drawingDirectionMatters)
        case .customTapSequence:
            return config == .init(customTapSequence: config.customTapSequence)
        case .firstTouchThenRelease:
            return config == .init(firstTouchFingerCount: config.firstTouchFingerCount,
                                   releasedFingerCount: config.releasedFingerCount)
        default:
            return false
        }
    }
}
