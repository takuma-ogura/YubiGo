import AppKit
import IOKit

@MainActor public final class USBDeviceService {
    public static let shared = USBDeviceService()

    private var profile = GestureProfile()
    private var recognizer = USBDeviceRecognizer()
    private var notificationPort: IONotificationPortRef?
    private var connectedIterator: io_iterator_t = 0
    private var disconnectedIterator: io_iterator_t = 0

    private init() {}

    public func start(profile: GestureProfile) {
        self.profile = profile
        guard notificationPort == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        notificationPort = port
        if let source = IONotificationPortGetRunLoopSource(port) {
            CFRunLoopAddSource(CFRunLoopGetMain(), source.takeUnretainedValue(), .commonModes)
        }
        observe(type: kIOMatchedNotification, kind: .connected, iterator: &connectedIterator)
        observe(type: kIOTerminatedNotification, kind: .disconnected, iterator: &disconnectedIterator)
    }

    public nonisolated static func deviceInfo(properties: [String: Any]) -> USBDeviceInfo {
        USBDeviceInfo(name: string(properties, keys: ["USB Product Name", "USB Vendor Name", "Product Name"]),
                      serial: string(properties, keys: ["kUSBSerialNumberString", "USB Serial Number", "USB Serial Number String"]),
                      vendorID: int(properties["idVendor"]),
                      productID: int(properties["idProduct"]))
    }

    private func observe(type: String, kind: USBDeviceTriggerKind, iterator: inout io_iterator_t) {
        guard let port = notificationPort,
              let matching = IOServiceMatching("IOUSBHostDevice") else { return }
        let callback: IOServiceMatchingCallback = kind == .connected ? usbConnectedCallback : usbDisconnectedCallback
        IOServiceAddMatchingNotification(port, type, matching, callback, nil, &iterator)
        drain(iterator, kind: kind, fireActions: false)
    }

    fileprivate func drain(_ iterator: io_iterator_t, kind: USBDeviceTriggerKind, fireActions: Bool = true) {
        while true {
            let service = IOIteratorNext(iterator)
            guard service != 0 else { break }
            defer { IOObjectRelease(service) }
            guard fireActions, let info = Self.deviceInfo(service: service) else { continue }
            emit(USBDeviceEvent(kind: kind, device: info))
        }
    }

    private nonisolated static func deviceInfo(service: io_service_t) -> USBDeviceInfo? {
        var properties: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &properties, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dictionary = properties?.takeRetainedValue() as? [String: Any] else { return nil }
        return deviceInfo(properties: dictionary)
    }

    private func emit(_ event: USBDeviceEvent) {
        guard let action = EventTapService.usbDeviceAction(event: event,
                                                           profile: profile,
                                                           frontmostBundleID: NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
                                                           recognizer: recognizer) else { return }
        EventTapService.log("USB device event recognized: \(event.kind.rawValue) \(event.device.name ?? "unknown") -> \(action.displayName)")
        GestureActionExecutor.execute(action)
    }

    private nonisolated static func string(_ properties: [String: Any], keys: [String]) -> String? {
        keys.lazy.compactMap { properties[$0] as? String }.first
    }

    private nonisolated static func int(_ value: Any?) -> Int? {
        if let number = value as? NSNumber { return number.intValue }
        return value as? Int
    }
}

private let usbConnectedCallback: IOServiceMatchingCallback = { _, iterator in
    Task { @MainActor in
        USBDeviceService.shared.drain(iterator, kind: .connected)
    }
}

private let usbDisconnectedCallback: IOServiceMatchingCallback = { _, iterator in
    Task { @MainActor in
        USBDeviceService.shared.drain(iterator, kind: .disconnected)
    }
}
