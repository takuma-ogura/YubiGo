public struct FinderContextMenuTriggerEvent: Codable, Hashable, Sendable {
    public var targetPath: String
    public var selectedItemPaths: [String]
    public var triggeredUUID: String?

    public init(targetPath: String, selectedItemPaths: [String], triggeredUUID: String? = nil) {
        self.targetPath = targetPath
        self.selectedItemPaths = selectedItemPaths
        self.triggeredUUID = triggeredUUID
    }
}

public struct FinderContextMenuTrigger: Codable, Hashable, Sendable {
    public var triggeredUUID: String?

    public init(triggeredUUID: String? = nil) {
        self.triggeredUUID = triggeredUUID
    }
}

public struct FinderContextMenuTriggerRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: FinderContextMenuTriggerEvent,
                          trigger: FinderContextMenuTrigger) -> Bool {
        guard let expected = trigger.triggeredUUID?.trimmingCharacters(in: .whitespacesAndNewlines),
              !expected.isEmpty,
              expected != "*" else { return true }
        return event.triggeredUUID?.caseInsensitiveCompare(expected) == .orderedSame
    }
}
