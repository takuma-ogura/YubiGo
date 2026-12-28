import Foundation

/// Keep CLI requests out of the GUI startup path.
public struct AgentTransport {
    typealias Object = [String: Any]
    let commands: [String: String]
    let request: (Data) throws -> Data

    public static func runClientIfNeeded() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let mode = args.first, mode.hasPrefix("--"), mode != "--enable-agent" else { return }
        let transport = AgentTransport(commands: AgentCommands.help) { try socket().call($0) }
        let result =
            mode == "--cli" ? transport.cli(Array(args.dropFirst())) : failure("Unknown option. See ybgo help.")
        FileHandle.standardOutput.write(result + Data([10]))
        exit(object(result)?["ok"] as? Bool == true ? 0 : 1)
    }

    public static func startIfEnabled(_ handle: @escaping @MainActor @Sendable (Data) -> Data) -> DispatchSourceRead? {
        guard CommandLine.arguments.dropFirst().first == "--enable-agent" else { return nil }
        defer { unsetenv("METAL_AGENT_TOKEN") }
        do {
            return try socket().listen { input in DispatchQueue.main.sync { handle(input) } }
        } catch {
            FileHandle.standardError.write(failure(message(error)) + Data([10]))
            return nil
        }
    }

    private static func socket() throws -> AgentSocket {
        try AgentSocket(
            token: ProcessInfo.processInfo.environment["METAL_AGENT_TOKEN"] ?? "",
            bundle: Bundle.main.bundleIdentifier ?? "MetalApp.unbundled")
    }

    private static func object(_ data: Data) -> Object? {
        (try? JSONSerialization.jsonObject(with: data)) as? Object
    }

    private static func json(_ object: Object) -> Data {
        (try? JSONSerialization.data(withJSONObject: object))
            ?? Data(#"{"ok":false,"error":"Invalid JSON response"}"#.utf8)
    }

    static func failure(_ description: String) -> Data {
        json(["ok": false, "error": description])
    }

    private static func message(_ error: Error) -> String {
        (error as? AgentConnectionError)?.rawValue ?? AgentConnectionError.authentication.rawValue
    }

    func cli(_ args: [String]) -> Data {
        guard let command = args.first, args.count <= 2 else {
            return Self.failure("Usage: ybgo <command> [JSON object | -]. See ybgo help.")
        }
        var arguments = Object()
        if args.count == 2 {
            let data: Data
            if args[1] == "-" {
                var buffer = Data()
                while true {
                    let chunk = FileHandle.standardInput.availableData
                    if chunk.isEmpty { break }
                    buffer.append(chunk)
                    guard buffer.count <= AgentSocket.limit else {
                        return Self.failure(AgentConnectionError.size.rawValue)
                    }
                }
                data = buffer
            } else {
                data = Data(args[1].utf8)
            }
            guard let value = Self.object(data) else { return Self.failure("Expected a JSON object.") }
            arguments = value
        }
        if command == "help", arguments.isEmpty { return Self.json(["ok": true, "result": commands]) }
        guard commands[command] != nil else { return Self.failure("Unknown command. See ybgo help.") }
        do {
            return try request(JSONSerialization.data(withJSONObject: ["command": command, "arguments": arguments]))
        } catch {
            return Self.failure(Self.message(error))
        }
    }
}
