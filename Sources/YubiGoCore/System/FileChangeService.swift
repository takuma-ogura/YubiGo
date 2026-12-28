import AppKit
import CoreServices

@MainActor public final class FileChangeService {
    public static let shared = FileChangeService()

    private var profile = GestureProfile()
    private var recognizer = FileChangeRecognizer()
    private var stream: FSEventStreamRef?
    private var watchedPaths = Set<String>()

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        let paths = Set(profile.rules.flatMap { $0.configuration?.fileChangeTrigger?.paths ?? [] })
        guard paths != watchedPaths else { return }
        stop()
        watchedPaths = paths
        guard !paths.isEmpty else { return }

        var context = FSEventStreamContext(version: 0,
                                           info: Unmanaged.passUnretained(self).toOpaque(),
                                           retain: nil,
                                           release: nil,
                                           copyDescription: nil)
        stream = FSEventStreamCreate(kCFAllocatorDefault,
                                     fileChangeCallback,
                                     &context,
                                     Array(paths) as CFArray,
                                     FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
                                     0.5,
                                     FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes |
                                                              kFSEventStreamCreateFlagFileEvents |
                                                              kFSEventStreamCreateFlagNoDefer))
        guard let stream else { return }
        FSEventStreamSetDispatchQueue(stream, .main)
        FSEventStreamStart(stream)
    }

    public nonisolated static func events(path: String, flags: FSEventStreamEventFlags) -> [FileChangeEvent] {
        let isDirectory = has(flags, kFSEventStreamEventFlagItemIsDir)
        let isFile = has(flags, kFSEventStreamEventFlagItemIsFile) || !isDirectory
        if has(flags, kFSEventStreamEventFlagItemRenamed) {
            return isDirectory
                ? [FileChangeEvent(kind: .directoryRenamed, path: path)]
                : [.init(kind: .fileRenamedOrMovedIntoFolder, path: path), .init(kind: .fileMovedOutOfFolder, path: path)]
        }
        if has(flags, kFSEventStreamEventFlagItemCreated) {
            return [FileChangeEvent(kind: isDirectory ? .directoryCreated : .fileCreated, path: path)]
        }
        if has(flags, kFSEventStreamEventFlagItemRemoved) {
            return [FileChangeEvent(kind: isDirectory ? .directoryRemoved : .fileRemoved, path: path)]
        }
        if has(flags, kFSEventStreamEventFlagItemModified) {
            return [FileChangeEvent(kind: isFile ? .fileModified : .directoryModified, path: path)]
        }
        return []
    }

    fileprivate func handle(paths: [String], flags: [FSEventStreamEventFlags]) {
        for (path, flags) in zip(paths, flags) {
            emit(Self.events(path: path, flags: flags))
        }
    }

    private func emit(_ events: [FileChangeEvent]) {
        for event in events {
            guard let action = EventTapService.fileChangeAction(
                event: event,
                profile: profile,
                frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                recognizer: recognizer
            ) else { continue }
            EventTapService.log("File change recognized: \(event.kind.rawValue) \(event.path) -> \(action.displayName)")
            GestureActionExecutor.execute(action)
        }
    }

    private func stop() {
        guard let stream else { return }
        FSEventStreamStop(stream)
        FSEventStreamInvalidate(stream)
        FSEventStreamRelease(stream)
        self.stream = nil
    }

    private nonisolated static func has(_ flags: FSEventStreamEventFlags, _ flag: Int) -> Bool {
        flags & FSEventStreamEventFlags(flag) != 0
    }
}

private let fileChangeCallback: FSEventStreamCallback = { _, info, count, paths, flags, _ in
    guard let info else { return }
    let service = Unmanaged<FileChangeService>.fromOpaque(info).takeUnretainedValue()
    let pathList = unsafeBitCast(paths, to: NSArray.self) as? [String] ?? []
    let flagList = Array(UnsafeBufferPointer(start: flags, count: count))
    Task { @MainActor in
        service.handle(paths: pathList, flags: flagList)
    }
}
