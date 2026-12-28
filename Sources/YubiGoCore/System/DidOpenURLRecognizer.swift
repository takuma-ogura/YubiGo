import Foundation

public struct DidOpenURLEvent: Codable, Hashable, Sendable {
    public var url: String
    public var sourceApplicationPath: String?

    public init(url: String, sourceApplicationPath: String? = nil) {
        self.url = url
        self.sourceApplicationPath = sourceApplicationPath
    }
}

public struct DidOpenURLTrigger: Codable, Hashable, Sendable {
    public var pattern: String?

    public init(pattern: String?) {
        self.pattern = pattern
    }
}

public struct DidOpenURLRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: DidOpenURLEvent, trigger: DidOpenURLTrigger) -> Bool {
        guard let pattern = trigger.pattern, pattern != "*" else { return true }
        if pattern.contains("*") {
            return event.url.range(of: Self.regex(fromGlob: pattern), options: .regularExpression) != nil
        }
        return event.url.range(of: pattern, options: .regularExpression) != nil
    }

    private static func regex(fromGlob glob: String) -> String {
        "^" + NSRegularExpression.escapedPattern(for: glob).replacingOccurrences(of: "\\*", with: ".*") + "$"
    }
}
