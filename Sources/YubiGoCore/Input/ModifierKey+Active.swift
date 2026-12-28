import AppKit

extension ModifierKey {
    static var active: Set<ModifierKey> {
        let flags = NSEvent.modifierFlags
        var result = Set<ModifierKey>()
        if flags.contains(.command) { result.insert(.command) }
        if flags.contains(.option) { result.insert(.option) }
        if flags.contains(.control) { result.insert(.control) }
        if flags.contains(.shift) { result.insert(.shift) }
        if flags.contains(.function) { result.insert(.function) }
        return result
    }
}
