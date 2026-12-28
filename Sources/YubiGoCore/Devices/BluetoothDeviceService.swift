import AppKit
@preconcurrency import IOBluetooth

@MainActor public final class BluetoothDeviceService: NSObject {
    public static let shared = BluetoothDeviceService()

    private var profile = GestureProfile()
    private var recognizer = BluetoothDeviceRecognizer()
    private var connectNotification: IOBluetoothUserNotification?
    private var disconnectNotifications: [String: IOBluetoothUserNotification] = [:]

    private override init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard connectNotification == nil else { return }
        connectNotification = IOBluetoothDevice.register(forConnectNotifications: self,
                                                         selector: #selector(handleConnect(_:device:)))
    }

    public nonisolated static func deviceInfo(name: String?,
                                              address: String?,
                                              vendorID: Int? = nil,
                                              productID: Int? = nil) -> BluetoothDeviceInfo {
        BluetoothDeviceInfo(name: name, serial: address, vendorID: vendorID, productID: productID)
    }

    @objc private nonisolated func handleConnect(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        Task { @MainActor in self.handleConnectOnMain(device) }
    }

    @objc private nonisolated func handleDisconnect(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        Task { @MainActor in self.handleDisconnectOnMain(device) }
    }

    private func handleConnectOnMain(_ device: IOBluetoothDevice) {
        registerDisconnectNotification(for: device)
        emit(BluetoothDeviceEvent(kind: .connected, device: Self.deviceInfo(device)))
    }

    private func handleDisconnectOnMain(_ device: IOBluetoothDevice) {
        let info = Self.deviceInfo(device)
        if let address = info.serial {
            disconnectNotifications.removeValue(forKey: address)
        }
        emit(BluetoothDeviceEvent(kind: .disconnected, device: info))
    }

    private func registerDisconnectNotification(for device: IOBluetoothDevice) {
        guard let address = device.addressString else { return }
        disconnectNotifications[address] = device.register(forDisconnectNotification: self,
                                                           selector: #selector(handleDisconnect(_:device:)))
    }

    private nonisolated static func deviceInfo(_ device: IOBluetoothDevice) -> BluetoothDeviceInfo {
        deviceInfo(name: device.name ?? device.nameOrAddress,
                   address: device.addressString)
    }

    private func emit(_ event: BluetoothDeviceEvent) {
        guard let action = EventTapService.bluetoothDeviceAction(
            event: event,
            profile: profile,
            frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
            recognizer: recognizer
        ) else { return }
        EventTapService.log("Bluetooth device event recognized: \(event.kind.rawValue) \(event.device.name ?? "unknown") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }
}
