import AppKit

@MainActor public final class VariableTriggerService {
    public static let shared = VariableTriggerService()

    private var profile = GestureProfile()
    private var recognizer = VariableTriggerRecognizer()
    private var values = [String: String]()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
    }

    public func setVariable(_ name: String, value: String?) {
        let oldValue = values[name]
        values[name] = value
        for event in Self.events(name: name, oldValue: oldValue, newValue: value) {
            emit(event)
        }
    }

    // 監視停止時の破棄では変数変更アクションを発火させない。
    func discard(_ name: String) {
        values[name] = nil
    }

    public func stringVariable(_ name: String) -> String? {
        values[name]
    }

    public nonisolated static func events(name: String,
                                          oldValue: String?,
                                          newValue: String?) -> [VariableTriggerEvent] {
        guard oldValue != newValue else { return [] }
        var result = [VariableTriggerEvent(kind: .variableValueChanged, name: name, value: newValue)]
        if name.hasPrefix("dynamic_") {
            result.append(VariableTriggerEvent(kind: .dynamicJSVariable, name: name, value: newValue))
        }
        return result
    }

    private func emit(_ event: VariableTriggerEvent) {
        guard let action = EventTapService.variableTriggerAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Variable trigger recognized: \(event.name) -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
