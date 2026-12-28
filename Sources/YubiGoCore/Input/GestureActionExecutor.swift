import Cocoa

public enum GestureEventStep: Equatable, Sendable {
    case keyDown(ShortcutKey)
    case keyUp(ShortcutKey)
    case leftMouseDown
    case leftMouseUp
    case mouseDown(MouseClickButton)
    case mouseUp(MouseClickButton)
}

struct RunningTargetApplication: Equatable, Sendable {
    let processIdentifier: Int32
    let bundleIdentifier: String?
    let bundlePath: String?
}

public struct GestureActionExecutor {
    static let syntheticKeyboardEventSourceUserData: Int64 = 0x4D65_7461_6C4B_6579
    static let syntheticMouseEventSourceUserData: Int64 = 0x4D65_7461_6C4D_6F75

    static func markSyntheticKeyboardEvent(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: syntheticKeyboardEventSourceUserData)
    }

    static func isSyntheticKeyboardEvent(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(.eventSourceUserData) == syntheticKeyboardEventSourceUserData
    }

    static func markSyntheticMouseEvent(_ event: CGEvent) {
        event.setIntegerValueField(.eventSourceUserData, value: syntheticMouseEventSourceUserData)
    }

    static func isSyntheticMouseEvent(_ event: CGEvent) -> Bool {
        event.getIntegerValueField(.eventSourceUserData) == syntheticMouseEventSourceUserData
    }

    static func makeSyntheticKeyboardEvent(
        key: ShortcutKey,
        keyDown: Bool,
        flags: CGEventFlags
    ) -> CGEvent? {
        guard
            let event = CGEvent(
                keyboardEventSource: nil,
                virtualKey: key.keyCode,
                keyDown: keyDown)
        else { return nil }
        markSyntheticKeyboardEvent(event)
        event.flags = flags
        return event
    }

    static let validClickCounts = 1...100

    public static func plan(for action: GestureAction) -> [GestureEventStep] {
        switch action {
        case .keyboardShortcut(let keys):
            return keys.map(GestureEventStep.keyDown) + keys.reversed().map(GestureEventStep.keyUp)
        case .targetedShortcut(let keys, _, _):
            return keys.map(GestureEventStep.keyDown) + keys.reversed().map(GestureEventStep.keyUp)
        case .commandLeftClick:
            return [.keyDown(.command), .leftMouseDown, .leftMouseUp, .keyUp(.command)]
        case .mouseClick(let button, let clickCount, let modifiers, let phase):
            guard validClickCounts.contains(clickCount) else { return [] }
            let clickSteps = switch phase {
            case .click:
                Array(repeating: [GestureEventStep.mouseDown(button), .mouseUp(button)], count: clickCount).flatMap { $0 }
            case .down:
                [GestureEventStep.mouseDown(button)]
            case .up:
                [GestureEventStep.mouseUp(button)]
            }
            return modifiers.map(GestureEventStep.keyDown) + clickSteps + modifiers.reversed().map(GestureEventStep.keyUp)
        case .appSwitcher:
            return plan(for: .keyboardShortcut([.command, .tab]))
        }
    }

    public static func execute(_ action: GestureAction) {
        switch action {
        case .keyboardShortcut(let keys):
            executeKeyboardShortcut(keys)
            return
        case .targetedShortcut(let keys, let target, let activate):
            executeTargetedKeyboardShortcut(keys, target: target, activate: activate)
            return
        case .appSwitcher:
            executeKeyboardShortcut([.command, .tab])
            return
        case .commandLeftClick, .mouseClick:
            break
        }

        var flags: CGEventFlags = []
        for step in plan(for: action) {
            post(step, flags: flags)
            switch step {
            case .keyDown(let key): flags.insert(key.eventFlag)
            case .keyUp(let key): flags.remove(key.eventFlag)
            case .leftMouseDown, .leftMouseUp, .mouseDown, .mouseUp: break
            }
        }
    }

    private static func post(_ step: GestureEventStep, flags: CGEventFlags) {
        switch step {
        case .keyDown(let key):
            postKey(key, keyDown: true, flags: flags.union(key.eventFlag))
        case .keyUp(let key):
            postKey(key, keyDown: false, flags: flags.subtracting(key.eventFlag))
        case .leftMouseDown:
            postMouse(.leftMouseDown, flags: flags)
        case .leftMouseUp:
            postMouse(.leftMouseUp, flags: flags)
        case .mouseDown(let button):
            postMouse(button.downEventType, button: button.cgButton, flags: flags)
        case .mouseUp(let button):
            postMouse(button.upEventType, button: button.cgButton, flags: flags)
        }
    }

    private static func postKey(_ key: ShortcutKey, keyDown: Bool, flags: CGEventFlags) {
        guard let event = makeSyntheticKeyboardEvent(key: key, keyDown: keyDown, flags: flags) else { return }
        event.post(tap: .cghidEventTap)
    }

    private static let modifierFlagMask: CGEventFlags = [
        .maskCommand, .maskShift, .maskAlternate, .maskControl, .maskSecondaryFn,
    ]

    private static func currentPhysicalModifierFlags() -> CGEventFlags {
        CGEventSource.flagsState(.hidSystemState).intersection(modifierFlagMask)
    }

    private static func executeKeyboardShortcut(_ keys: [ShortcutKey]) {
        let activeModifiers = currentPhysicalModifierFlags()
        for event in keyboardShortcutEvents(for: keys, activeModifiers: activeModifiers) {
            event.post(tap: .cghidEventTap)
        }
    }

    static func resolveTargetApplication(
        target: String,
        applications: [RunningTargetApplication],
        activeApplication: RunningTargetApplication? = nil
    ) -> RunningTargetApplication? {
        guard !target.isEmpty else { return nil }
        let normalized = target.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if normalized == "active app" {
            guard let activeApplication,
                activeApplication.processIdentifier > 0,
                applications.contains(where: { $0.processIdentifier == activeApplication.processIdentifier })
            else { return nil }
            return activeApplication
        }
        let path = standardizedAppPath(target)
        let matches = applications.filter {
            guard $0.processIdentifier > 0 else { return false }
            if let path {
                return $0.bundlePath.map { standardizedAppPath($0) == path } ?? false
            }
            return $0.bundleIdentifier == target
        }
        return matches.count == 1 ? matches[0] : nil
    }

    private static func executeTargetedKeyboardShortcut(
        _ keys: [ShortcutKey],
        target: String,
        activate: Bool
    ) {
        let runningApplications = NSWorkspace.shared.runningApplications.filter { !$0.isTerminated }
        let applications = runningApplications.compactMap { app -> RunningTargetApplication? in
            guard !app.isTerminated else { return nil }
            return RunningTargetApplication(
                processIdentifier: app.processIdentifier,
                bundleIdentifier: app.bundleIdentifier,
                bundlePath: app.bundleURL?.standardizedFileURL.path)
        }
        let activeApplication = NSWorkspace.shared.frontmostApplication.flatMap { app in
            RunningTargetApplication(
                processIdentifier: app.processIdentifier,
                bundleIdentifier: app.bundleIdentifier,
                bundlePath: app.bundleURL?.standardizedFileURL.path)
        }
        guard
            let resolved = resolveTargetApplication(
                target: target,
                applications: applications,
                activeApplication: activeApplication),
            let app = runningApplications.first(where: {
                $0.processIdentifier == resolved.processIdentifier && $0.processIdentifier > 0
            }),
            !app.isTerminated
        else { return }
        if activate, !app.activate(options: []) { return }
        guard !app.isTerminated else { return }
        let activeModifiers = currentPhysicalModifierFlags()
        for event in keyboardShortcutEvents(for: keys, activeModifiers: activeModifiers) {
            event.postToPid(resolved.processIdentifier)
        }
    }

    private static func standardizedAppPath(_ value: String) -> String? {
        guard value.hasPrefix("/") else { return nil }
        let path = URL(fileURLWithPath: value).standardizedFileURL.path
        return path.hasSuffix(".app") ? path : nil
    }

    static func keyboardShortcutEvents(
        for keys: [ShortcutKey],
        activeModifiers: CGEventFlags = []
    ) -> [CGEvent] {
        let modifiers = keys.filter(\.isModifier)
        let ordinaryKeys = keys.filter { !$0.isModifier }
        func append(
            _ key: ShortcutKey,
            keyDown: Bool,
            flags: CGEventFlags,
            to events: inout [CGEvent]
        ) -> Bool {
            let event = makeSyntheticKeyboardEvent(key: key, keyDown: keyDown, flags: flags)
            guard let event else { return false }
            events.append(event)
            return true
        }

        var events = [CGEvent]()
        if ordinaryKeys.isEmpty {
            var flags: CGEventFlags = []
            for key in modifiers {
                flags.insert(key.eventFlag)
                guard append(key, keyDown: true, flags: flags, to: &events) else { return [] }
            }
            for key in modifiers.reversed() {
                flags.remove(key.eventFlag)
                guard append(key, keyDown: false, flags: flags, to: &events) else { return [] }
            }
            return events
        }

        let modifierFlags = modifiers.reduce(CGEventFlags()) { $0.union($1.eventFlag) }
        for key in ordinaryKeys {
            guard append(key, keyDown: true, flags: modifierFlags, to: &events) else { return [] }
        }
        for key in ordinaryKeys.reversed() {
            guard append(key, keyDown: false, flags: modifierFlags, to: &events) else { return [] }
        }
        if ordinaryKeys.contains(.tab),
           let commandKey = modifiers.first(where: { $0 == .command || $0 == .rightCommand }),
           !activeModifiers.contains(.maskCommand),
           let release = makeSyntheticKeyboardEvent(
               key: commandKey,
               keyDown: false,
               flags: activeModifiers.intersection(modifierFlagMask))
        {
            release.type = .flagsChanged
            events.append(release)
        }
        return events
    }

    private static func postMouse(_ type: CGEventType, flags: CGEventFlags) {
        postMouse(type, button: .left, flags: flags)
    }

    private static func postMouse(_ type: CGEventType, button: CGMouseButton, flags: CGEventFlags) {
        let location = CGEvent(source: nil)?.location ?? .zero
        guard let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: location, mouseButton: button)
        else { return }
        markSyntheticMouseEvent(event)
        event.flags = flags
        event.post(tap: .cghidEventTap)
    }
}

private extension MouseClickButton {
    var cgButton: CGMouseButton {
        switch self {
        case .left: .left
        case .right: .right
        case .middle: .center
        case .button3: CGMouseButton(rawValue: 3) ?? .center
        case .button4: CGMouseButton(rawValue: 4) ?? .center
        case .button5: CGMouseButton(rawValue: 5) ?? .center
        case .button6: CGMouseButton(rawValue: 6) ?? .center
        case .button7: CGMouseButton(rawValue: 7) ?? .center
        case .button8: CGMouseButton(rawValue: 8) ?? .center
        }
    }

    var downEventType: CGEventType {
        switch self {
        case .left: .leftMouseDown
        case .right: .rightMouseDown
        case .middle, .button3, .button4, .button5, .button6, .button7, .button8: .otherMouseDown
        }
    }

    var upEventType: CGEventType {
        switch self {
        case .left: .leftMouseUp
        case .right: .rightMouseUp
        case .middle, .button3, .button4, .button5, .button6, .button7, .button8: .otherMouseUp
        }
    }
}

private extension ShortcutKey {
    var isModifier: Bool {
        eventFlag != []
    }

    var eventFlag: CGEventFlags {
        switch self {
        case .command, .rightCommand: .maskCommand
        case .shift, .rightShift: .maskShift
        case .option, .rightOption: .maskAlternate
        case .control, .rightControl: .maskControl
        case .function: .maskSecondaryFn
        default: []
        }
    }
}
