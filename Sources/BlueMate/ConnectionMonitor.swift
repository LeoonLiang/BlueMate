import IOBluetooth

@MainActor
final class ConnectionMonitor: NSObject {
    private var registration: IOBluetoothUserNotification?
    private var disconnects: [String: IOBluetoothUserNotification] = [:]
    private var retry: Task<Void, Never>?
    private let model: AppModel

    init(model: AppModel) {
        self.model = model
    }

    func setEnabled(_ enabled: Bool) {
        if enabled, registration == nil {
            registration = IOBluetoothDevice.register(forConnectNotifications: self, selector: #selector(changed(_:device:)))
        } else if !enabled {
            registration?.unregister()
            registration = nil
            disconnects.values.forEach { $0.unregister() }
            disconnects.removeAll()
            retry?.cancel()
        }
    }

    func watch(_ devices: [BTDevice]) {
        guard registration != nil else { return }
        let ids = Set(devices.map(\.id))
        for key in disconnects.keys where !ids.contains(key) {
            disconnects.removeValue(forKey: key)?.unregister()
        }
        for id in ids where disconnects[id] == nil {
            disconnects[id] = IOBluetoothDevice(addressString: id)?.register(forDisconnectNotification: self, selector: #selector(changed(_:device:)))
        }
    }

    @objc nonisolated private func changed(_ notification: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        Task { @MainActor in
            guard registration != nil else { return }
            model.refresh()
            retry?.cancel()
            retry = Task {
                // The profiler can lag behind the physical connection and audio negotiation.
                try? await Task.sleep(for: .seconds(2))
                if !Task.isCancelled { model.refresh() }
            }
        }
    }
}
