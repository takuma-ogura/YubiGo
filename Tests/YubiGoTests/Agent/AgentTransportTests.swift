import Foundation
import Testing

@testable import YubiGoCore

struct AgentTransportTests {
    private let commands = ["status": "Read status", "settings.set": "Update cursorSpeed"]
    private let token = String(repeating: "a", count: 64)

    private func object(_ data: Data) throws -> [String: Any] {
        let value = try JSONSerialization.jsonObject(with: data)
        return try #require(value as? [String: Any])
    }

    @Test func cliRejectsBadInputBeforeConnecting() throws {
        let cli = AgentTransport(commands: commands) { _ in
            Issue.record("Unexpected IPC")
            return Data()
        }
        for args in [[], ["bad"], ["status", "null"], ["status", "{}", "{}"], ["status", "{"]] {
            let response = try object(cli.cli(args))
            #expect(response["ok"] as? Bool == false)
            #expect(response["error"] as? String != nil)
        }
        let help = try object(cli.cli(["help"]))
        #expect(help["result"] as? [String: String] == commands)
    }

    @Test func cliDispatchesSettingsPatch() throws {
        let transport = AgentTransport(commands: commands) { request in
            let value = try? JSONSerialization.jsonObject(with: request) as? [String: Any]
            #expect(value?["command"] as? String == "settings.set")
            #expect(value?["arguments"] as? [String: Double] == ["cursorSpeed": 2.5])
            return Data(#"{"ok":true,"result":"done"}"#.utf8)
        }
        let cli = try object(transport.cli(["settings.set", #"{"cursorSpeed":2.5}"#]))
        #expect(cli["ok"] as? Bool == true)
    }

    @Test func socketAuthenticatesBothEndsAndIsolatesBuilds() throws {
        let bundle = UUID().uuidString
        let connection = try AgentSocket(token: token, bundle: bundle)
        let wrongKey = try AgentSocket(token: String(repeating: "b", count: 64), bundle: bundle)
        let dev = try AgentSocket(token: token, bundle: bundle + ".dev")
        #expect(throws: (any Error).self) { try AgentSocket(token: "short", bundle: bundle) }
        let request = Data(repeating: 111, count: 512 * 1024)
        #expect(throws: (any Error).self) { try connection.call(request) }
        let server = try connection.listen { input in
            #expect(input == request)
            return input
        }
        defer { server.cancel() }
        #expect(throws: (any Error).self) { try dev.call(request) }
        #expect(throws: (any Error).self) { try wrongKey.call(Data("invalid".utf8)) }
        #expect(throws: (any Error).self) { try connection.listen { $0 } }
        #expect(try connection.call(request) == request)
    }

    @Test func stalledConnectionTimesOut() throws {
        let bundle = UUID().uuidString
        let server = try AgentSocket(token: token, bundle: bundle).listen { data in
            Thread.sleep(forTimeInterval: 0.25)
            return data
        }
        defer { server.cancel() }
        let client = try AgentSocket(token: token, bundle: bundle, timeout: 0.05)
        #expect(throws: AgentConnectionError.timeout) { try client.call(Data()) }
    }

    @Test func cliReportsConnectionFailure() throws {
        let transport = AgentTransport(commands: commands) { _ in throw AgentConnectionError.unavailable }
        let result = try object(transport.cli(["status"]))
        #expect(result["ok"] as? Bool == false)
        #expect(result["error"] as? String == AgentConnectionError.unavailable.rawValue)
    }
}
