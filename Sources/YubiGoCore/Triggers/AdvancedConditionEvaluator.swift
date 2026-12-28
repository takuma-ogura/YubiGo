import Foundation

public struct AdvancedConditionEvaluator: Sendable {
    public var variables: [String: String]

    public init(variables: [String: String]) {
        self.variables = variables
    }

    public func evaluate(_ expression: String) -> Bool? {
        let trimmed = expression.trimmingCharacters(in: .whitespacesAndNewlines)
        for op in Self.operators {
            guard let range = trimmed.range(of: op.token, options: [.caseInsensitive]) else { continue }
            let left = String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let right = Self.unquote(String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines))
            guard let current = value(for: left) else { return nil }
            return op.matches(current, right)
        }
        return nil
    }

    private func value(for name: String) -> String? {
        variables[name] ?? variables[Self.aliases[name.lowercased()] ?? ""]
    }

    private static func unquote(_ value: String) -> String {
        guard value.count >= 2,
              let first = value.first,
              let last = value.last,
              (first == "\"" && last == "\"") || (first == "'" && last == "'") else { return value }
        return String(value.dropFirst().dropLast())
    }

    private static let aliases = [
        "frontmost app": "BTTActiveAppName",
        "active app": "BTTActiveAppName",
        "frontmost app bundle identifier": "BTTActiveAppBundleIdentifier",
        "active app bundle identifier": "BTTActiveAppBundleIdentifier",
    ]

    private static let operators = [
        Operator(token: " does not contain ") { !$0.localizedCaseInsensitiveContains($1) },
        Operator(token: " contains ") { $0.localizedCaseInsensitiveContains($1) },
        Operator(token: " is not ") { $0.caseInsensitiveCompare($1) != .orderedSame },
        Operator(token: " is ") { $0.caseInsensitiveCompare($1) == .orderedSame },
        Operator(token: "!=") { $0 != $1 },
        Operator(token: "==") { $0 == $1 },
        Operator(token: ">=") { Self.compare($0, $1) >= 0 },
        Operator(token: "<=") { Self.compare($0, $1) <= 0 },
        Operator(token: ">") { Self.compare($0, $1) > 0 },
        Operator(token: "<") { Self.compare($0, $1) < 0 },
    ]

    private static func compare(_ left: String, _ right: String) -> Int {
        if let l = Double(left), let r = Double(right) {
            return l == r ? 0 : (l > r ? 1 : -1)
        }
        return left.localizedStandardCompare(right).rawValue
    }

    private struct Operator: Sendable {
        var token: String
        var matches: @Sendable (String, String) -> Bool
    }
}
