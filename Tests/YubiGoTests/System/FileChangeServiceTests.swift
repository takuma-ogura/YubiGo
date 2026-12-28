import CoreServices
import Testing
@testable import YubiGoCore

@Suite struct FileChangeServiceTests {
    @Test func mapsFSEventFlagsToBTTFileChangeKinds() {
        #expect(FileChangeService.events(
            path: "/tmp/watch/new",
            flags: FSEventStreamEventFlags(kFSEventStreamEventFlagItemIsDir | kFSEventStreamEventFlagItemCreated)
        ) == [FileChangeEvent(kind: .directoryCreated, path: "/tmp/watch/new")])

        #expect(FileChangeService.events(
            path: "/tmp/watch/file.txt",
            flags: FSEventStreamEventFlags(kFSEventStreamEventFlagItemIsFile | kFSEventStreamEventFlagItemModified)
        ) == [FileChangeEvent(kind: .fileModified, path: "/tmp/watch/file.txt")])

        #expect(FileChangeService.events(
            path: "/tmp/watch/file.txt",
            flags: FSEventStreamEventFlags(kFSEventStreamEventFlagItemIsFile | kFSEventStreamEventFlagItemRenamed)
        ) == [
            FileChangeEvent(kind: .fileRenamedOrMovedIntoFolder, path: "/tmp/watch/file.txt"),
            FileChangeEvent(kind: .fileMovedOutOfFolder, path: "/tmp/watch/file.txt"),
        ])
    }
}
