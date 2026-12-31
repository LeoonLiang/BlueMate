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
    @Published var blueutilAvailable = true
    @Published var systemBluetoothIconVisible = true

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
    var onThemeChange: ((Theme) -> Void)?
    var onStyleChange: ((PopupStyle) -> Void)?
    var onScan: (([BTDevice], [String]) -> Void)?
    var preview: ((String) -> Void)?
    let updater = UpdateController()
    private var tracker = ConnectionTracker()
    private var pendingRefresh = false
    private var bannerTask: Task<Void, Never>?
    private var updaterObserver: AnyCancellable?

    init() {
        L10n.language = language
        blueutilAvailable = BluetoothService.blueutilPath != nil
        updaterObserver = updater.objectWillChange.sink { [weak self] _ in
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
            let scanned = await Task.detached(priority: .userInitiated) {
                (scan: BluetoothService.scanSync(), sysIconVisible: BluetoothService.systemBluetoothIconVisibleSync())
            }.value
            let result = scanned.scan

            systemBluetoothIconVisible = scanned.sysIconVisible
            blueutilAvailable = BluetoothService.blueutilPath != nil
            if let error = result.errorMessage, result.devices.isEmpty {
                scanError = error
            } else {
                scanError = nil
                powered = result.powered
                devices = result.devices
                let connected = powered ? devices.filter(\.connected) : []
                let added = tracker.update(connected.map(\.id))
                onScan?(connected, added)
            }
            refreshing = false
            if pendingRefresh {
                pendingRefresh = false
                refresh()
            }
        }
    }

    func toggle(_ device: BTDevice) {
        guard !busyDevices.contains(device.address) else { return }
        busyDevices.insert(device.address)
        Task {
            defer { busyDevices.remove(device.address) }
            do {
                try await Task.detached(priority: .userInitiated) {
                    try BluetoothService.setConnection(address: device.address, connect: !device.connected)
                }.value
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                refresh()
                // 连接/断开真正生效需要几秒（音频设备还要等 A2DP 协商），再补一次刷新
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                refresh()
            } catch {
                showBanner(error.localizedDescription, isError: true)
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
                try? await Task.sleep(nanoseconds: 3_500_000_000)
                if let blueutil = BluetoothService.blueutilPath {
                    for address in previouslyConnected {
                        _ = try? await Task.detached(priority: .userInitiated) {
                            try Shell.runSync(blueutil, ["--connect", address], timeout: 10)
                        }.value
                    }
                }
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                refresh()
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
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                refresh()
                showBanner(L10n.tr(on ? "蓝牙已开启" : "蓝牙已关闭"), isError: false)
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
                try? await Task.sleep(nanoseconds: 1_200_000_000)
                refresh()
                showBanner(L10n.tr(target ? "已恢复显示系统蓝牙图标" : "已隐藏系统蓝牙图标，由蓝牙管家接管该位置"), isError: false)
            } catch {
                showBanner(error.localizedDescription, isError: true)
                refresh()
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
