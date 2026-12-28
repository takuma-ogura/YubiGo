import Foundation

public enum FileChangeKind: Int, Codable, Hashable, Sendable {
    case all = 0
    case directoryCreated = 1
    case directoryRemoved = 2
    case directoryRenamed = 3
    case directoryModified = 4
    case fileCreated = 5
    case fileRemoved = 6
    case fileRenamedOrMovedIntoFolder = 7
    case fileModified = 8
    case fileMovedOutOfFolder = 9
}

public struct FileChangeEvent: Codable, Hashable, Sendable {
    public var kind: FileChangeKind
    public var path: String

    public init(kind: FileChangeKind, path: String) {
        self.kind = kind
        self.path = path
    }
}

public struct FileChangeTrigger: Codable, Hashable, Sendable {
    public var paths: [String]
    public var kind: FileChangeKind

    public init(paths: [String], kind: FileChangeKind = .all) {
        self.paths = paths.filter { !$0.isEmpty }
        self.kind = kind
    }
}

public struct FileChangeRecognizer: Sendable {
    public init() {}

    public func recognize(_ event: FileChangeEvent, trigger: FileChangeTrigger) -> Bool {
        (trigger.kind == .all || trigger.kind == event.kind) && trigger.paths.contains {
            event.path == $0 || event.path.hasPrefix($0.hasSuffix("/") ? $0 : $0 + "/")
        }
    }
}
