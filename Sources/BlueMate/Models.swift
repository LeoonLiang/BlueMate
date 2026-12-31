import AppKit

struct BTDevice: Identifiable, Hashable {
    let address: String
    var name: String
    var connected: Bool
    var minorType: String?
    var services: [String]
    var batteries: [Battery] = []

    var id: String { address }

    var hasA2DP: Bool { services.contains("A2DP") }

    var isAudioDevice: Bool {
        let t = (minorType ?? "").lowercased()
        return t.contains("headphone") || t.contains("headset") || t.contains("speaker") || t.contains("earbud")
    }

    /// 服务列表缺失时，不能据此推断音频异常。
    var a2dpMissingWarning: Bool { connected && isAudioDevice && !services.isEmpty && !hasA2DP }

    var isHID: Bool {
        if services.contains("HID") { return true }
        let t = (minorType ?? "").lowercased()
        return t.contains("keyboard") || t.contains("mouse") || t.contains("trackpad")
    }

    var typeLabel: String {
        let t = (minorType ?? "").lowercased()
        if t.contains("headphone") || t.contains("headset") || t.contains("earbud") { return L10n.tr("耳机") }
        if t.contains("speaker") { return L10n.tr("音箱") }
        if t.contains("keyboard") { return L10n.tr("键盘") }
        if t.contains("trackpad") { return L10n.tr("触控板") }
        if t.contains("mouse") { return L10n.tr("鼠标") }
        if t.contains("phone") { return L10n.tr("手机") }
        if t.contains("computer") || t.contains("laptop") { return L10n.tr("电脑") }
        return L10n.tr("蓝牙设备")
    }

    var iconName: String {
        let product = name.lowercased()
        if product.contains("airpods max") { return "airpodsmax" }
        if product.contains("airpods pro") { return "airpodspro" }
        if product.contains("airpods") { return "airpods" }
        if product.contains("trackpad") { return "rectangle" }
        if product.contains("magic mouse") { return "magicmouse" }
        if product.contains("magic keyboard") { return "keyboard" }
        let t = (minorType ?? "").lowercased()
        if t.contains("headphone") || t.contains("headset") || t.contains("earbud") { return "headphones" }
        if t.contains("speaker") { return "hifispeaker.fill" }
        if t.contains("keyboard") { return "keyboard" }
        if t.contains("mouse") || t.contains("trackpad") { return "computermouse" }
        if t.contains("phone") { return "iphone" }
        if t.contains("computer") || t.contains("laptop") { return "laptopcomputer" }
        return "dot.radiowaves.left.and.right"
    }

    var detailText: String {
        guard connected, isAudioDevice else { return typeLabel }
        switch (hasA2DP, services.contains("HFP")) {
        case (true, true): return L10n.tr("音乐和通话")
        case (true, false): return L10n.tr("音乐播放")
        case (false, true): return L10n.tr("语音通话")
        case (false, false): return typeLabel
        }
    }
}

struct ScanResult {
    var powered: Bool
    var devices: [BTDevice]
    var errorMessage: String?
}

struct Battery: Hashable {
    let label: String
    let percent: Int

    init?(_ label: String, _ raw: String?) {
        guard let raw, let value = Int(raw.trimmingCharacters(in: CharacterSet(charactersIn: "% "))),
              (0...100).contains(value) else { return nil }
        self.label = label
        percent = value
    }
}

struct ConnectionTracker {
    /// 同一设备在这段时间内重连不重复弹窗，除非手动点击「连接」。
    static let reconnectWindow: TimeInterval = 300

    private var previous: Set<String>?
    private var lastSeen: [String: Date] = [:]
    private var forced: Set<String> = []

    mutating func force(_ id: String) { forced.insert(id) }

    mutating func cancelForce(_ id: String) { forced.remove(id) }

    mutating func update(_ current: [String], mode: ReminderMode = .smart, now: Date = Date()) -> [String] {
        let currentSet = Set(current)
        guard let previous else {
            self.previous = currentSet
            lastSeen = Dictionary(uniqueKeysWithValues: currentSet.map { ($0, now) })
            forced.subtract(currentSet)
            return []
        }
        var reminded: [String] = []
        for id in current where !previous.contains(id) {
            let manual = forced.remove(id) != nil
            if manual || mode == .always {
                reminded.append(id)
            } else if let seen = lastSeen[id], now.timeIntervalSince(seen) < Self.reconnectWindow {
                continue
            } else {
                reminded.append(id)
            }
        }
        self.previous = currentSet
        forced.subtract(currentSet)
        lastSeen = lastSeen.filter { currentSet.contains($0.key) || now.timeIntervalSince($0.value) < Self.reconnectWindow }
        for id in currentSet { lastSeen[id] = now }
        return reminded
    }
}

enum ReminderMode: String, CaseIterable {
    case smart = "短时重连不重复", always = "总是提醒"

    var title: String { L10n.tr(rawValue) }
}

enum Theme: String, CaseIterable {
    case system = "跟随系统", light = "浅色", dark = "深色"

    var title: String { L10n.tr(rawValue) }

    var appearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum PopupStyle: String, CaseIterable {
    case card = "居中卡片", compact = "右上角胶囊", off = "关闭"

    var title: String { L10n.tr(rawValue) }
}
