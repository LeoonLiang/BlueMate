import Foundation
import IOBluetooth

enum BluetoothService {
    static let systemProfilerPath = "/usr/sbin/system_profiler"
    static let osascriptPath = "/usr/bin/osascript"

    // MARK: - 设备扫描（system_profiler -json，约 0.1 秒）

    private struct SPDocument: Decodable {
        let SPBluetoothDataType: [SPControllerBlock]?
    }

    private struct SPControllerBlock: Decodable {
        let controller_properties: SPControllerProperties?
        let device_connected: [[String: SPDeviceRecord]]?
        let device_not_connected: [[String: SPDeviceRecord]]?
    }

    private struct SPControllerProperties: Decodable {
        let controller_state: String?
    }

    private struct BatteryReading: Decodable {
        let raw: String?

        init(from decoder: Decoder) throws {
            let value = try decoder.singleValueContainer()
            if let number = try? value.decode(Int.self) {
                raw = String(number)
            } else {
                raw = try? value.decode(String.self)
            }
        }
    }

    private struct SPDeviceRecord: Decodable {
        let device_address: String?
        let device_minorType: String?
        let device_services: String?
        let device_batteryLevelMain: BatteryReading?
        let device_batteryLevelLeft: BatteryReading?
        let device_batteryLevelRight: BatteryReading?
        let device_batteryLevelCase: BatteryReading?

        var batteries: [Battery] {
            var levels = [Battery("左", device_batteryLevelLeft?.raw), Battery("右", device_batteryLevelRight?.raw)].compactMap { $0 }
            if levels.isEmpty, let main = Battery("", device_batteryLevelMain?.raw) { levels.append(main) }
            if let box = Battery("盒", device_batteryLevelCase?.raw) { levels.append(box) }
            return levels
        }
    }

    static func scanSync() -> ScanResult {
        let result: ProcessResult
        do {
            result = try Shell.runSync(systemProfilerPath, ["SPBluetoothDataType", "-json"], timeout: 15)
        } catch {
            return ScanResult(powered: true, devices: [], errorMessage: L10n.trf("system_profiler 启动失败：%@", error.localizedDescription))
        }
        guard result.ok else {
            let detail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = detail.isEmpty ? "" : L10n.trf("：%@", String(detail.prefix(120)))
            return ScanResult(powered: true, devices: [], errorMessage: L10n.trf("system_profiler 退出码 %d%@", Int(result.status), suffix))
        }
        guard let data = result.stdout.data(using: .utf8), !data.isEmpty else {
            return ScanResult(powered: true, devices: [], errorMessage: L10n.tr("system_profiler 无输出"))
        }
        return parseScan(data)
    }

    static func parseScan(_ data: Data) -> ScanResult {
        let document: SPDocument
        do {
            document = try JSONDecoder().decode(SPDocument.self, from: data)
        } catch {
            return ScanResult(powered: true, devices: [], errorMessage: L10n.trf("解析蓝牙数据失败：%@", error.localizedDescription))
        }
        guard let block = document.SPBluetoothDataType?.first else {
            return ScanResult(powered: true, devices: [], errorMessage: L10n.tr("蓝牙数据为空"))
        }

        guard block.controller_properties != nil || block.device_connected != nil || block.device_not_connected != nil else {
            return ScanResult(powered: false, devices: [], errorMessage: L10n.tr("未检测到蓝牙控制器，请检查系统蓝牙设置。"))
        }
        var devices: [BTDevice] = []

        func merge(_ entries: [[String: SPDeviceRecord]]?, connected: Bool) {
            guard let entries else { return }
            for entry in entries {
                for (name, record) in entry {
                    guard let rawAddress = record.device_address else { continue }
                    let address = normalizeAddress(rawAddress)
                    let services = parseServices(record.device_services)
                    if let index = devices.firstIndex(where: { $0.address == address }) {
                        if connected {
                            devices[index].connected = true
                            devices[index].name = name
                            devices[index].minorType = record.device_minorType ?? devices[index].minorType
                            devices[index].services = services
                        }
                    } else {
                        devices.append(BTDevice(
                            address: address,
                            name: name,
                            connected: connected,
                            minorType: record.device_minorType,
                            services: services,
                            batteries: connected ? record.batteries : []
                        ))
                    }
                }
            }
        }

        merge(block.device_connected, connected: true)
        merge(block.device_not_connected, connected: false)

        devices.sort { a, b in
            if a.connected != b.connected { return a.connected && !b.connected }
            if a.isAudioDevice != b.isAudioDevice { return a.isAudioDevice && !b.isAudioDevice }
            return a.name.localizedStandardCompare(b.name) == .orderedAscending
        }

        let state = block.controller_properties?.controller_state ?? "attrib_on"
        return ScanResult(powered: state != "attrib_off", devices: devices, errorMessage: nil)
    }

    /// "0x800019 < HFP AVRCP A2DP ACL >" -> ["HFP", "AVRCP", "A2DP", "ACL"]
    static func parseServices(_ raw: String?) -> [String] {
        guard let raw,
              let left = raw.firstIndex(of: "<"),
              let right = raw.lastIndex(of: ">"),
              left < right
        else { return [] }
        let inner = raw[raw.index(after: left)..<right]
        return inner.split(whereSeparator: { $0 == " " }).map(String.init)
    }

    static func normalizeAddress(_ raw: String) -> String {
        raw.uppercased().replacingOccurrences(of: "-", with: ":")
    }

    /// 不启动子进程，仅通过 IOBluetooth 读取配对设备与连接状态；供面板打开时的轻量轮询使用。
    static func fastDeviceStatesSync() -> [String: Bool]? {
        guard let paired = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] else { return nil }
        var states: [String: Bool] = [:]
        for device in paired {
            guard let address = device.addressString else { continue }
            states[normalizeAddress(address)] = device.isConnected()
        }
        return states
    }

    // MARK: - 动作（调用随应用内置的 blueutil）

    static var bundledBlueutilPath: String? {
        guard let path = Bundle.main.resourceURL?.appendingPathComponent("blueutil").path,
              FileManager.default.isExecutableFile(atPath: path)
        else { return nil }
        return path
    }

    private static func runBlueutil(_ arguments: [String], timeout: TimeInterval = 20) throws -> ProcessResult {
        guard let path = bundledBlueutilPath else {
            throw ShellError(message: L10n.tr("内置的 blueutil 不可用，请重新安装 BlueMate"))
        }
        return try Shell.runSync(path, arguments, timeout: timeout)
    }

    private static func actionFailure(_ verb: String, _ result: ProcessResult) -> ShellError {
        let detail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
        if detail.isEmpty {
            return ShellError(message: L10n.trf("%@失败：若是首次操作，请在系统「蓝牙」授权弹窗中点「允许」（或在 系统设置 → 隐私与安全性 → 蓝牙 中开启蓝牙管家）", verb))
        }
        return ShellError(message: L10n.trf("%@失败：%@", verb, detail))
    }

    static func setConnection(address: String, connect: Bool) throws {
        let result = try runBlueutil([connect ? "--connect" : "--disconnect", address])
        if !result.ok {
            throw actionFailure(L10n.tr(connect ? "连接" : "断开"), result)
        }
    }

    static func setPowerSync(_ on: Bool) throws {
        let result = try runBlueutil(["--power", on ? "1" : "0"], timeout: 15)
        if !result.ok {
            throw actionFailure(L10n.tr("切换蓝牙开关"), result)
        }
    }

    private typealias PowerStateGetter = @convention(c) () -> Int32

    // 与 blueutil 使用同一个 IOBluetooth 电源状态符号；只读取，供面板轮询判断电源是否变化。
    private static let powerStateGetter: PowerStateGetter? = {
        guard let handle = dlopen("/System/Library/Frameworks/IOBluetooth.framework/IOBluetooth", RTLD_LAZY) else {
            return nil
        }
        return dlsym(handle, "IOBluetoothPreferenceGetControllerPowerState")
            .map { unsafeBitCast($0, to: PowerStateGetter.self) }
    }()

    static func controllerPowerStateSync() -> Bool? {
        powerStateGetter.map { $0() != 0 }
    }

    /// 结束 bluetoothd，launchd 会自动拉起；需要管理员授权（系统密码弹窗）
    static func restartDaemonSync() throws {
        let script = "do shell script \"killall bluetoothd\" with administrator privileges"
        let result = try Shell.runSync(osascriptPath, ["-e", script], timeout: 300)
        if !result.ok {
            let err = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            if err.contains("-128") || err.localizedCaseInsensitiveContains("User canceled") {
                throw ShellError(message: L10n.tr("已取消管理员授权，蓝牙未重启"))
            }
            throw ShellError(message: err.isEmpty ? L10n.tr("重启蓝牙失败") : err)
        }
    }

    // MARK: - 系统蓝牙菜单栏图标（控制中心模块）

    private static let controlCenterDomain = "com.apple.controlcenter"
    private static let defaultsPath = "/usr/bin/defaults"

    /// com.apple.controlcenter（-currentHost）里 Bluetooth 模块可见性：
    /// 18 = 菜单栏 + 控制中心，8 = 仅控制中心（菜单栏图标隐藏）
    static func systemBluetoothIconVisibleSync() -> Bool {
        let value = CFPreferencesCopyValue(
            "Bluetooth" as CFString,
            controlCenterDomain as CFString,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        )
        guard let number = value as? Int else { return true }
        return number != 8
    }

    static func setSystemBluetoothIconVisibleSync(_ visible: Bool) throws {
        let result = try Shell.runSync(
            defaultsPath,
            ["-currentHost", "write", controlCenterDomain, "Bluetooth", "-int", visible ? "18" : "8"],
            timeout: 10
        )
        if !result.ok {
            let detail = result.stderr.trimmingCharacters(in: .whitespacesAndNewlines)
            let suffix = detail.isEmpty ? "" : L10n.trf("：%@", detail)
            throw ShellError(message: L10n.tr("切换系统蓝牙图标失败") + suffix)
        }
    }
}
