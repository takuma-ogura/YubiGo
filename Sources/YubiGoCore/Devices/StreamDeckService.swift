import AppKit

@MainActor public final class StreamDeckService {
    public static let shared = StreamDeckService()

    private var profile = GestureProfile()
    private let recognizer = StreamDeckRecognizer()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func handle(_ event: StreamDeckEvent) {
        for (name, value) in Self.variables(for: event) {
            VariableTriggerService.shared.setVariable(name, value: value)
        }
        guard let action = EventTapService.streamDeckAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Stream Deck \(event.name ?? event.uuid ?? "") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated static func variables(for event: StreamDeckEvent) -> [String: String] {
        var values = [
            "BTTStreamDeckInput": String(describing: event.input),
            "BTTStreamDeckPhase": event.phase.rawValue,
        ]
        if let uuid = event.uuid { values["BTTStreamDeckUUID"] = uuid }
        if let name = event.name { values["BTTStreamDeckButtonName"] = name }
        if let deviceSerial = event.deviceSerial { values["BTTStreamDeckSN"] = deviceSerial }
        if let row = event.row { values["BTTStreamDeckRow"] = String(row) }
        if let column = event.column { values["BTTStreamDeckColumn"] = String(column) }
        for (key, value) in event.payload {
            values["BTTStreamDeck_\(key)"] = value
        }
        return values
    }
}
