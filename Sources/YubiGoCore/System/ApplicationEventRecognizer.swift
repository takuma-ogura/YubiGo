import Foundation

public enum ApplicationEventKind: String, Codable, Hashable, Sendable {
    case appDidLaunch
    case appDidActivate
    case appDidDeactivate
    case appDidTerminate
    case appDidChange
    case switchToApplication
    case focusedWindowDidChange
    case focusedWindowOrTitleDidChange
    case switchToWindow
    case specificAppDidCreateWindow
    case specificAppDidDestroyWindow
}

public struct ApplicationEvent: Codable, Hashable, Sendable {
    public var kind: ApplicationEventKind
    public var appPath: String?
    public var bundleIdentifier: String?
    public var windowIdentifier: String?
    public var elementIdentifier: String?

    public init(kind: ApplicationEventKind,
                appPath: String? = nil,
                bundleIdentifier: String? = nil,
                windowIdentifier: String? = nil,
                elementIdentifier: String? = nil) {
        self.kind = kind
        self.appPath = appPath
        self.bundleIdentifier = bundleIdentifier
        self.windowIdentifier = windowIdentifier
        self.elementIdentifier = elementIdentifier
    }
}

public struct ApplicationEventTrigger: Codable, Hashable, Sendable {
    public var kind: ApplicationEventKind
    public var appPath: String?

    public init(kind: ApplicationEventKind, appPath: String? = nil) {
        self.kind = kind
        self.appPath = appPath
    }
}

public struct ApplicationEventRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: ApplicationEvent, trigger: ApplicationEventTrigger) -> Bool {
        guard event.kind == trigger.kind else { return false }
        guard let triggerPath = trigger.appPath else { return true }
        return normalizedAppPath(event.appPath) == normalizedAppPath(triggerPath)
    }
}

private func normalizedAppPath(_ value: String?) -> String? {
    guard let value, !value.isEmpty else { return nil }
    let path = URL(string: value)?.isFileURL == true ? URL(string: value)?.path : value
    return path.map { URL(fileURLWithPath: $0).standardizedFileURL.path }
}
