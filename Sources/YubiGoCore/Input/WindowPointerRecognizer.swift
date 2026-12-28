public enum WindowPointerTarget: String, Codable, Hashable, Sendable {
    case titlebar
    case menuBar
    case redWindowButton
    case orangeWindowButton
    case greenWindowButton
    case fullScreenButton

    public init?(role: String?, subrole: String?, title: String?) {
        let values = [role, subrole, title].compactMap { $0?.lowercased() }
        if values.contains(where: { $0.contains("closebutton") }) {
            self = .redWindowButton
        } else if values.contains(where: { $0.contains("minimizebutton") }) {
            self = .orangeWindowButton
        } else if values.contains(where: { $0.contains("fullscreenbutton") }) {
            self = .fullScreenButton
        } else if values.contains(where: { $0.contains("zoombutton") }) {
            self = .greenWindowButton
        } else if values.contains(where: { $0.contains("menubar") }) {
            self = .menuBar
        } else if values.contains(where: { $0.contains("titlebar") }) {
            self = .titlebar
        } else {
            return nil
        }
    }
}

public enum WindowPointerClick: String, Codable, Hashable, Sendable {
    case left
    case right
    case other
    case doubleLeft
}

public struct WindowPointerTrigger: Codable, Hashable, Sendable {
    public var target: WindowPointerTarget
    public var click: WindowPointerClick

    public init(target: WindowPointerTarget, click: WindowPointerClick) {
        self.target = target
        self.click = click
    }
}

public struct WindowPointerRecognizer: Sendable {
    public init() {}

    public func recognize(target: WindowPointerTarget,
                          buttonNumber: Int,
                          clickCount: Int,
                          trigger: WindowPointerTrigger) -> Bool {
        target == trigger.target && click(buttonNumber: buttonNumber, clickCount: clickCount) == trigger.click
    }

    private func click(buttonNumber: Int, clickCount: Int) -> WindowPointerClick? {
        if buttonNumber == 0 && clickCount >= 2 { return .doubleLeft }
        if buttonNumber == 0 { return .left }
        if buttonNumber == 1 { return .right }
        return .other
    }
}
