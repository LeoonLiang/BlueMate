import AppKit
import Combine
import ServiceManagement

struct ActionBanner: Identifiable, Equatable {
    let id = UUID()
    let text: String
    let isError: Bool
}

@MainActor
final class AppModel: ObservableObject {
    @Published var devices: [BTDevice] = []
    @Published var powered = true
    @Published var busyDevices: Set<String> = []
    @Published var restarting = false
    @Published var banner: ActionBanner?
    @Published var scanError: String?
    @Published var systemBluetoothIconVisible = BluetoothService.systemBluetoothIconVisibleSync()

    @Published private(set) var refreshing = false
    @Published private(set) var changingPower = false
    @Published var theme = Theme(rawValue: UserDefaults.standard.string(forKey: "theme") ?? "") ?? .system {
        didSet {
            UserDefaults.standard.set(theme.rawValue, forKey: "theme")
            onThemeChange?(theme)
        }
    }
    @Published var language = AppLanguage(rawValue: UserDefaults.standard.string(forKey: "language") ?? "") ?? .system {
        didSet {
            UserDefaults.standard.set(language.rawValue, forKey: "language")
            L10n.language = language
        }
    }
    @Published var popupStyle = PopupStyle(rawValue: UserDefaults.standard.string(forKey: "popupStyle") ?? "") ?? .card {
        didSet {
            UserDefaults.standard.set(popupStyle.rawValue, forKey: "popupStyle")
            tracker = ConnectionTracker()
            onStyleChange?(popupStyle)
            refresh()
        }
    }
    @Published var reminderMode = ReminderMode(rawValue: UserDefaults.standard.string(forKey: "reminderMode") ?? "") ?? .smart {
        didSet {
            UserDefaults.standard.set(reminderMode.rawValue, forKey: "reminderMode")
        }
    }
    var onThemeChange: ((Theme) -> Void)?
    var onStyleChange: ((PopupStyle) -> Void)?
    var onScan: (([BTDevice], [String]) -> Void)?
    var preview: ((ArtProduct) -> Void)?
    var onShowUpdate: (() -> Void)?
    var onShowArtwork: (() -> Void)?
    let artwork = ArtworkStore()
    let updater = UpdateController()
    private var tracker = ConnectionTracker()
    private var pendingRefresh = false
    private var scanWaiters: [CheckedContinuation<Void, Never>] = []
    private var bannerTask: Task<Void, Never>?
    private var updaterObserver: AnyCancellable?
    private var artworkObserver: AnyCancellable?

    init() {
        L10n.language = language
        updaterObserver = updater.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
        artworkObserver = artwork.objectWillChange.sink { [weak self] _ in
            self?.objectWillChange.send()
        }
    }

    @Published private(set) var loginStatus = SMAppService.mainApp.status

    func refreshLoginStatus() {
        loginStatus = SMAppService.mainApp.status
    }

    func setLoginEnabled(_ enabled: Bool) {
        do {
            try LoginAction.setEnabled(enabled)
        } catch {
            if SMAppService.mainApp.status != .requiresApproval {
                showBanner(L10n.trf("无法更改登录项。%@", error.localizedDescription), isError: true)
            }
        }
        refreshLoginStatus()
        if enabled && loginStatus == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    func refresh() {
        guard !refreshing else { pendingRefresh = true; return }
        refreshing = true
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                BluetoothService.scanSync()
            }.value

            if let error = result.errorMessage, result.devices.isEmpty {
                scanError = error
            } else {
                scanError = nil
                powered = result.powered
                devices = result.devices
                artwork.preloadArtwork(for: result.devices)
                let connected = powered ? devices.filter(\.connected) : []
                let added = tracker.update(connected.map(\.id), mode: reminderMode)
                onScan?(connected, added)
            }
            refreshing = false
            if pendingRefresh {
                pendingRefresh = false
                refresh()
            } else {
                resumeScanWaiters()
            }
        }
    }

    /// 轻量轮询：只在原生读取的电源/连接状态与当前列表不一致时才触发完整扫描（面板打开时每 6 秒调用）。
    func poll() {
        guard !refreshing else { return }
        Task {
            let snapshot = await Task.detached(priority: .utility) {
                (states: BluetoothService.fastDeviceStatesSync(), power: BluetoothService.controllerPowerStateSync())
            }.value
            guard !refreshing else { return }
            if let power = snapshot.power, power != powered {
                refresh()
                return
            }
            guard powered, let states = snapshot.states else { return }
            let current = Dictionary(uniqueKeysWithValues: devices.map { ($0.address, $0.connected) })
            if states != current { refresh() }
        }
    }

    func refreshSystemIcon() {
        let visible = BluetoothService.systemBluetoothIconVisibleSync()
        if visible != systemBluetoothIconVisible { systemBluetoothIconVisible = visible }
    }

    private func scanAndWait() async {
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            scanWaiters.append(continuation)
            refresh()
        }
    }

    private func resumeScanWaiters() {
        let waiters = scanWaiters
        scanWaiters.removeAll()
        waiters.forEach { $0.resume() }
    }

    private func pollScan(until condition: () -> Bool, timeout: TimeInterval) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(timeout)
        while true {
            await scanAndWait()
            if condition() { return true }
            if ContinuousClock.now >= deadline || Task.isCancelled { return false }
            try? await Task.sleep(for: .milliseconds(350))
        }
    }

    private func waitForPowerState(_ target: Bool, timeout: TimeInterval) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(timeout)
        while ContinuousClock.now < deadline {
            let state = await Task.detached(priority: .utility) {
                BluetoothService.controllerPowerStateSync()
            }.value
            if state == nil || state == target {
                await scanAndWait()
                if state == target { powered = target }
                if powered == target { return true }
            }
            if Task.isCancelled { return false }
            try? await Task.sleep(for: .milliseconds(300))
        }
        await scanAndWait()
        return false
    }

    private func waitForBluetoothReady(timeout: TimeInterval) async -> Bool {
        let deadline = ContinuousClock.now + .seconds(timeout)
        while ContinuousClock.now < deadline {
            await scanAndWait()
            if scanError == nil && powered { return true }
            if Task.isCancelled { return false }
            try? await Task.sleep(for: .milliseconds(500))
        }
        return false
    }

    private func connectDevices(_ addresses: [String]) async {
        guard !addresses.isEmpty else { return }
        await withTaskGroup(of: Void.self) { group in
            for address in addresses {
                group.addTask {
                    try? await Task.detached(priority: .userInitiated) {
                        try BluetoothService.setConnection(address: address, connect: true)
                    }.value
                }
            }
        }
    }

    private func reconnect(_ addresses: [String]) async {
        guard !addresses.isEmpty else { return }
        await connectDevices(addresses)
        try? await Task.sleep(for: .milliseconds(700))
        await scanAndWait()
        await connectDevices(addresses.filter { address in
            devices.first(where: { $0.address == address })?.connected != true
        })
    }

    func toggle(_ device: BTDevice) {
        guard !busyDevices.contains(device.address) else { return }
        let targetConnected = !device.connected
        busyDevices.insert(device.address)
        if targetConnected { tracker.force(device.address) }
        Task {
            defer { busyDevices.remove(device.address) }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try BluetoothService.setConnection(address: device.address, connect: targetConnected)
                }.value
                let confirmed = await pollScan(until: {
                    self.devices.first(where: { $0.address == device.address })?.connected == targetConnected
                }, timeout: 8)
                if !confirmed {
                    if targetConnected { tracker.cancelForce(device.address) }
                    showBanner(L10n.tr(targetConnected ? "连接超时，请重试" : "断开超时，请重试"), isError: true)
                }
            } catch {
                if targetConnected { tracker.cancelForce(device.address) }
                showBanner(error.localizedDescription, isError: true)
                refresh()
            }
        }
    }

    func restartBluetooth() {
        guard !restarting else { return }
        restarting = true
        let previouslyConnected = devices.filter(\.connected).map(\.address)
        showBanner(L10n.tr("等待管理员授权…"), isError: false)
        Task {
            defer { restarting = false }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try BluetoothService.restartDaemonSync()
                }.value
                showBanner(L10n.tr("蓝牙已重启，等待设备回连…"), isError: false)
                guard await waitForBluetoothReady(timeout: 10) else {
                    showBanner(L10n.tr("蓝牙服务未恢复，请稍后重试"), isError: true)
                    return
                }
                await reconnect(previouslyConnected)
                if !previouslyConnected.isEmpty {
                    _ = await pollScan(until: {
                        previouslyConnected.allSatisfy { address in
                            self.devices.first(where: { $0.address == address })?.connected == true
                        }
                    }, timeout: 10)
                }
                await scanAndWait()
                showBanner(L10n.tr("蓝牙已重启完成"), isError: false)
            } catch {
                showBanner(error.localizedDescription, isError: true)
            }
        }
    }

    func setPower(_ on: Bool) {
        guard !changingPower, !restarting else { return }
        changingPower = true
        Task {
            defer { changingPower = false }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try BluetoothService.setPowerSync(on)
                }.value
                if await waitForPowerState(on, timeout: 6) {
                    showBanner(L10n.tr(on ? "蓝牙已开启" : "蓝牙已关闭"), isError: false)
                } else {
                    showBanner(L10n.tr("操作超时，请重试"), isError: true)
                }
            } catch {
                showBanner(error.localizedDescription, isError: true)
                refresh()
            }
        }
    }

    func toggleSystemBluetoothIcon() {
        let target = !systemBluetoothIconVisible
        Task {
            do {
                try await Task.detached(priority: .userInitiated) {
                    try BluetoothService.setSystemBluetoothIconVisibleSync(target)
                }.value
                refreshSystemIcon()
                if systemBluetoothIconVisible == target {
                    showBanner(L10n.tr(target ? "已恢复显示系统蓝牙图标" : "已隐藏系统蓝牙图标，由蓝牙管家接管该位置"), isError: false)
                } else {
                    showBanner(L10n.tr("切换系统蓝牙图标失败"), isError: true)
                }
            } catch {
                showBanner(error.localizedDescription, isError: true)
                refreshSystemIcon()
            }
        }
    }

    func showBanner(_ text: String, isError: Bool = false) {
        banner = ActionBanner(text: text, isError: isError)
        bannerTask?.cancel()
        bannerTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled else { return }
            self?.banner = nil
        }
    }
}
