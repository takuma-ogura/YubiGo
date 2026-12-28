public enum SurfaceItemSurface: String, Codable, Hashable, Sendable {
    case touchBar
    case notchBar
    case floatingMenu
}

public struct SurfaceItemTriggerEvent: Codable, Hashable, Sendable {
    public var surface: SurfaceItemSurface
    public var uuid: String?
    public var name: String?
    public var payload: [String: String]

    public init(surface: SurfaceItemSurface, uuid: String? = nil, name: String? = nil, payload: [String: String] = [:]) {
        self.surface = surface
        self.uuid = uuid
        self.name = name
        self.payload = payload
    }
}

public struct SurfaceItemTrigger: Codable, Hashable, Sendable {
    public var surface: SurfaceItemSurface
    public var uuid: String?
    public var name: String?

    public init(surface: SurfaceItemSurface, uuid: String? = nil, name: String? = nil) {
        self.surface = surface
        self.uuid = uuid
        self.name = name
    }
}

public struct SurfaceItemTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: SurfaceItemTriggerEvent, trigger: SurfaceItemTrigger) -> Bool {
        guard event.surface == trigger.surface else { return false }
        if let expectedUUID = nonEmpty(trigger.uuid), expectedUUID != "*" {
            return event.uuid == expectedUUID
        }
        guard let expectedName = nonEmpty(trigger.name), expectedName != "*" else { return true }
        return event.name == expectedName
    }

    private func nonEmpty(_ value: String?) -> String? {
        let trimmed = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed?.isEmpty == false ? trimmed : nil
    }
}
