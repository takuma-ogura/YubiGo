import AppKit
import CoreWLAN

@MainActor public final class WiFiService: NSObject, CWEventDelegate {
    public static let shared = WiFiService()

    private let client = CWWiFiClient.shared()
    private var profile = GestureProfile()
    private var recognizer = WiFiRecognizer()
    private var isStarted = false

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        emitCurrentState()
        guard !isStarted else { return }
        client.delegate = self
        try? client.startMonitoringEvent(with: .ssidDidChange)
        isStarted = true
    }

    public nonisolated static func state(ssid: String?) -> WiFiState {
        WiFiState(ssid: ssid)
    }

    private func emitCurrentState(interfaceName: String? = nil) {
        let interface = interfaceName.flatMap(client.interface(withName:)) ?? client.interface()
        let state = Self.state(ssid: interface?.ssid())
        guard let action = EventTapService.wifiAction(state: state,
                                                      profile: profile,
                                                      frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                      recognizer: &recognizer) else { return }
        EventTapService.log("WiFi trigger recognized: \(state.ssid ?? "none") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    public nonisolated func ssidDidChangeForWiFiInterface(withName interfaceName: String) {
        Task { @MainActor in
            WiFiService.shared.emitCurrentState(interfaceName: interfaceName)
        }
    }
}
