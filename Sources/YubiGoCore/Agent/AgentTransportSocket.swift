import CryptoKit
import Darwin
import Foundation

enum AgentConnectionError: String, Error {
    case token = "Set METAL_AGENT_TOKEN to a random token of at least 32 characters."
    case unavailable = "No agent connection. Start this YubiGo! build with --enable-agent."
    case busy = "YubiGo! agent is already running or its socket is unavailable."
    case authentication = "Cannot authenticate the YubiGo! connection. Check METAL_AGENT_TOKEN."
    case timeout = "YubiGo! timed out. Check state before retrying a change."
    case size = "Message exceeds the 16 MiB limit."
}

/// Each connection carries one command. A fresh challenge binds the encrypted
/// request to this connection and the request tag binds the reply to the call.
struct AgentSocket: Sendable {
    static let limit = 16 * 1024 * 1024
    private let key: SymmetricKey
    private let directory: String
    private let path: String
    private let timeout: TimeInterval

    init(token: String, bundle: String, timeout: TimeInterval = 15) throws {
        guard token.count >= 32 else { throw AgentConnectionError.token }
        key = SymmetricKey(data: SHA256.hash(data: Data((bundle + "\0" + token).utf8)))
        directory = "/private/tmp/metal-agent-\(geteuid())"
        let identifier = SHA256.hash(data: Data(bundle.utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
        path = directory + "/" + identifier
        self.timeout = timeout
    }

    private func socketFD() throws -> Int32 {
        var info = stat()
        guard lstat(directory, &info) == 0, info.st_uid == geteuid(),
            info.st_mode & S_IFMT == S_IFDIR, info.st_mode & 0o077 == 0
        else {
            throw AgentConnectionError.unavailable
        }
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd != -1 else { throw AgentConnectionError.unavailable }
        guard fcntl(fd, F_SETFD, FD_CLOEXEC) == 0, fcntl(fd, F_SETFL, O_NONBLOCK) == 0 else {
            close(fd)
            throw AgentConnectionError.unavailable
        }
        return fd
    }

    private func withAddress(_ operation: (UnsafePointer<sockaddr>, socklen_t) -> Int32) -> Int32 {
        var address = sockaddr_un()
        address.sun_family = sa_family_t(AF_UNIX)
        address.sun_len = UInt8(MemoryLayout<sockaddr_un>.size)
        let length = socklen_t(address.sun_len)
        let bytes = Array(path.utf8) + [UInt8(0)]
        guard bytes.count <= MemoryLayout.size(ofValue: address.sun_path) else { return -1 }
        withUnsafeMutableBytes(of: &address.sun_path) { $0.copyBytes(from: bytes) }
        return withUnsafePointer(to: &address) { pointer in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { operation($0, length) }
        }
    }

    func call(_ data: Data) throws -> Data {
        guard data.count <= Self.limit else { throw AgentConnectionError.size }
        let fd = try socketFD()
        defer { close(fd) }
        let peer = Peer(fd: fd, timeout: timeout)
        if withAddress({ Darwin.connect(fd, $0, $1) }) != 0 {
            guard errno == EINPROGRESS else { throw AgentConnectionError.unavailable }
            try peer.wait(POLLOUT)
        }
        try peer.verify()
        let challenge = try peer.receive(32)
        let request = try ChaChaPoly.seal(data, using: key, authenticating: challenge)
        try peer.writeFrame(request.combined)
        let reply = try peer.readFrame()
        do {
            return try ChaChaPoly.open(.init(combined: reply), using: key, authenticating: request.tag)
        } catch {
            throw AgentConnectionError.authentication
        }
    }

    func listen(_ handle: @escaping @Sendable (Data) -> Data) throws -> DispatchSourceRead {
        guard mkdir(directory, 0o700) == 0 || errno == EEXIST else { throw AgentConnectionError.busy }
        let fd = try socketFD()
        let lockPath = path + ".lock"
        let lock = open(lockPath, O_CREAT | O_EXLOCK | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC, 0o600)
        guard lock != -1 else {
            close(fd)
            throw AgentConnectionError.busy
        }
        var old = stat()
        if lstat(path, &old) == 0, old.st_mode & S_IFMT == S_IFSOCK, old.st_uid == geteuid() {
            unlink(path)  // Only the lock owner may remove a stale socket.
        }
        guard withAddress({ Darwin.bind(fd, $0, $1) }) == 0, Darwin.listen(fd, 8) == 0 else {
            close(fd)
            close(lock)
            throw AgentConnectionError.busy
        }
        let source = DispatchSource.makeReadSource(fileDescriptor: fd, queue: DispatchQueue(label: "Metal.agent"))
        source.setCancelHandler {
            close(fd)
            unlink(path)
            unlink(lockPath)
            close(lock)
        }
        source.setEventHandler {
            let client = accept(fd, nil, nil)
            guard client != -1 else { return }
            defer { close(client) }
            // Invalid credentials or incomplete frames close only this connection.
            try? serve(Peer(fd: client, timeout: timeout), handle)
        }
        source.activate()
        return source
    }

    private func serve(_ peer: Peer, _ handle: (Data) -> Data) throws {
        try peer.verify()
        let challenge = SymmetricKey(size: .bits256).withUnsafeBytes { Data($0) }
        try peer.send(challenge)
        let request = try ChaChaPoly.SealedBox(combined: peer.readFrame())
        let data = try ChaChaPoly.open(request, using: key, authenticating: challenge)
        try peer.checkDeadline()
        var response = handle(data)
        if response.count > Self.limit {
            response = AgentTransport.failure(AgentConnectionError.size.rawValue)
        }
        let box = try ChaChaPoly.seal(response, using: key, authenticating: request.tag)
        try peer.writeFrame(box.combined)
    }

    private struct Peer {
        let fd: Int32
        let deadline: TimeInterval

        init(fd: Int32, timeout: TimeInterval) {
            self.fd = fd
            deadline = ProcessInfo.processInfo.systemUptime + timeout
        }

        func verify() throws {
            var uid = uid_t()
            var gid = gid_t()
            guard getpeereid(fd, &uid, &gid) == 0, uid == geteuid(),
                fcntl(fd, F_SETFD, FD_CLOEXEC) == 0, fcntl(fd, F_SETFL, O_NONBLOCK) == 0,
                fcntl(fd, F_SETNOSIGPIPE, 1) == 0
            else { throw AgentConnectionError.authentication }
        }

        func checkDeadline() throws {
            guard deadline > ProcessInfo.processInfo.systemUptime else { throw AgentConnectionError.timeout }
        }

        func wait(_ events: Int32) throws {
            var descriptor = pollfd(fd: fd, events: Int16(events), revents: 0)
            repeat {
                try checkDeadline()
                let remaining = Int32(max(1, (deadline - ProcessInfo.processInfo.systemUptime) * 1000))
                let result = poll(&descriptor, 1, remaining)
                if result > 0 { return }
                if result == 0 { throw AgentConnectionError.timeout }
            } while errno == EINTR
            throw AgentConnectionError.authentication
        }

        func writeFrame(_ data: Data) throws {
            try send(withUnsafeBytes(of: UInt32(data.count).bigEndian) { Data($0) })
            try send(data)
        }

        func readFrame() throws -> Data {
            let count = try receive(4).withUnsafeBytes { Int($0.loadUnaligned(as: UInt32.self).bigEndian) }
            guard count <= AgentSocket.limit + 28 else { throw AgentConnectionError.size }
            return try receive(count)
        }

        func receive(_ count: Int) throws -> Data {
            var data = Data(count: count)
            try data.withUnsafeMutableBytes { bytes in
                try transfer(count, POLLIN) { offset in
                    Darwin.read(fd, bytes.baseAddress!.advanced(by: offset), count - offset)
                }
            }
            return data
        }

        func send(_ data: Data) throws {
            try data.withUnsafeBytes { bytes in
                try transfer(data.count, POLLOUT) { offset in
                    Darwin.write(fd, bytes.baseAddress!.advanced(by: offset), data.count - offset)
                }
            }
        }

        private func transfer(_ count: Int, _ events: Int32, _ operation: (Int) -> Int) throws {
            var offset = 0
            while offset < count {
                try wait(events)
                let n = operation(offset)
                if n < 0 && (errno == EINTR || errno == EAGAIN) { continue }
                guard n > 0 else { throw AgentConnectionError.authentication }
                offset += n
            }
        }
    }
}
