import Foundation

enum AppLanguage: String, CaseIterable {
    case system, zh, en

    var title: String {
        switch self {
        case .system: return L10n.tr("跟随系统")
        case .zh: return "简体中文"
        case .en: return "English"
        }
    }

    var resolved: String {
        switch self {
        case .zh: return "zh"
        case .en: return "en"
        case .system:
            let preferred = Locale.preferredLanguages.first ?? "en"
            return preferred.lowercased().hasPrefix("zh") ? "zh" : "en"
        }
    }
}

enum L10n {
    static var language: AppLanguage = .system

    static var isEnglish: Bool { language.resolved == "en" }

    static func tr(_ zh: String) -> String {
        guard isEnglish, let en = english[zh] else { return zh }
        return en
    }

    static func trf(_ zh: String, _ args: CVarArg...) -> String {
        String(format: tr(zh), arguments: args)
    }

    private static let english: [String: String] = [
        "跟随系统": "System",
        "浅色": "Light",
        "深色": "Dark",
        "居中卡片": "Centered Card",
        "右上角胶囊": "Top-Right Capsule",
        "关闭": "Off",
        "取消": "Cancel",
        "蓝牙": "BlueMate",
        "蓝牙开关": "Bluetooth",
        "蓝牙管家": "BlueMate",
        "返回设备": "Back to Devices",
        "BlueMate 设置": "BlueMate Settings",
        "系统蓝牙设置…": "System Bluetooth Settings…",
        "退出 BlueMate": "Quit BlueMate",
        "刷新设备": "Refresh Devices",
        "关闭蓝牙？": "Turn Off Bluetooth?",
        "所有蓝牙设备都会断开，包括键盘和鼠标。": "All Bluetooth devices will disconnect, including keyboards and mice.",
        "关闭蓝牙": "Turn Off Bluetooth",
        "正在重启…": "Restarting…",
        "正在切换…": "Switching…",
        "无法获取蓝牙状态": "Unable to Read Bluetooth Status",
        "已关闭": "Off",
        "已开启": "On",
        "无法更改登录项。%@": "Unable to change login item. %@",
        "等待管理员授权…": "Waiting for administrator authorization…",
        "蓝牙已重启，等待设备回连…": "Bluetooth restarted. Waiting for devices to reconnect…",
        "蓝牙已重启完成": "Bluetooth restarted",
        "蓝牙已开启": "Bluetooth turned on",
        "蓝牙服务未恢复，请稍后重试": "Bluetooth service did not recover. Please try again later.",
        "操作超时，请重试": "Operation timed out. Please try again.",
        "连接超时，请重试": "Connection timed out. Please try again.",
        "断开超时，请重试": "Disconnect timed out. Please try again.",
        "已恢复显示系统蓝牙图标": "System Bluetooth icon restored",
        "已隐藏系统蓝牙图标，由蓝牙管家接管该位置": "System Bluetooth icon hidden — BlueMate takes its slot",
        "语言": "Language",
        "外观": "Appearance",
        "连接弹窗": "Connection Popup",
        "预览": "Preview",
        "设备连接时显示 %.0f 秒。电量以系统读数为准。": "Shown for %.0f seconds when a device connects. Battery levels come from the system.",
        "登录时自动启动": "Launch at Login",
        "前往系统设置…": "Open System Settings…",
        "请在登录项中允许 BlueMate": "Allow BlueMate in Login Items",
        "系统蓝牙菜单栏图标": "System Bluetooth Menu Bar Icon",
        "显示系统蓝牙菜单栏图标": "Show System Bluetooth Menu Bar Icon",
        "连接故障排查": "Connection Troubleshooting",
        "重启蓝牙…": "Restart Bluetooth…",
        "重启蓝牙服务？": "Restart Bluetooth Service?",
        "所有设备会短暂断开，随后尝试自动重连。此操作需要管理员授权。": "All devices will disconnect briefly and then try to reconnect automatically. Administrator authorization is required.",
        "重启蓝牙": "Restart Bluetooth",
        "软件更新": "Software Update",
        "版本 %@（%@）": "Version %@ (%@)",
        "从 GitHub 检查新版本并自动安装。": "Check GitHub for new versions and install them automatically.",
        "正在检查…": "Checking…",
        "已是最新版本": "You're up to date",
        "发现新版本 %@": "New version %@ available",
        "正在下载 %d%%": "Downloading %d%%",
        "正在下载…": "Downloading…",
        "正在安装并重启…": "Installing and relaunching…",
        "下载并更新": "Download & Update",
        "检查更新": "Check for Updates",
        "正在读取设备…": "Reading devices…",
        "蓝牙已关闭": "Bluetooth Is Off",
        "打开上方开关以连接设备。": "Use the switch above to turn it on.",
        "暂无配对设备": "No Paired Devices",
        "在下方「系统蓝牙设置」中添加设备。": "Add devices in System Bluetooth Settings below.",
        "重试": "Retry",
        "已连接": "Connected",
        "未连接": "Not Connected",
        "音乐可能无声，试试重新连接": "Audio may be muted — try reconnecting",
        "断开": "Disconnect",
        "连接": "Connect",
        "断开「%@」？": "Disconnect “%@”?",
        "连接「%@」": "Connect “%@”",
        "断开「%@」": "Disconnect “%@”",
        "断开输入设备后可能无法操作电脑。": "You may not be able to control your Mac after disconnecting an input device.",
        "连接弹窗配图": "Popup Artwork",
        "自动识别": "Auto Detect",
        "复制地址 · %@": "Copy Address · %@",
        "预览 · %@": "Preview · %@",
        "连接预览": "Connection Preview",
        "关闭提醒": "Dismiss",
        "耳机": "Headphones",
        "音箱": "Speaker",
        "键盘": "Keyboard",
        "触控板": "Trackpad",
        "鼠标": "Mouse",
        "手机": "Phone",
        "电脑": "Computer",
        "蓝牙设备": "Bluetooth Device",
        "音乐和通话": "Music & Calls",
        "音乐播放": "Music Playback",
        "语音通话": "Voice Calls",
        "左": "L",
        "右": "R",
        "盒": "C",
        "更新标签格式无效：%@": "Invalid release tag: %@",
        "该版本没有适用于当前芯片的安装包（%@）": "This release has no package for this Mac (%@)",
        "GitHub 返回了无法识别的数据": "GitHub returned an unrecognized response",
        "下载失败（HTTP %d）": "Download failed (HTTP %d)",
        "更新包内容不完整": "The update package is incomplete",
        "更新包不是 BlueMate 应用": "The update package is not BlueMate",
        "更新包校验失败：内容与发布记录不一致": "Update verification failed: the download does not match the release record",
        "更新包版本不符：期望 %@，实际 %@": "Update version mismatch: expected %@, got %@",
        "请先把 BlueMate 放进「应用程序」文件夹再更新": "Move BlueMate to the Applications folder before updating",
        "替换应用失败：%@": "Failed to replace the app: %@",
        "更新已安装，请手动重新打开 BlueMate": "Update installed. Please reopen BlueMate manually.",
        "system_profiler 启动失败：%@": "Failed to launch system_profiler: %@",
        "system_profiler 退出码 %d%@": "system_profiler exited with code %d%@",
        "：%@": ": %@",
        "system_profiler 无输出": "system_profiler returned no output",
        "解析蓝牙数据失败：%@": "Failed to parse Bluetooth data: %@",
        "蓝牙数据为空": "Bluetooth data is empty",
        "未检测到蓝牙控制器，请检查系统蓝牙设置。": "No Bluetooth controller found. Check System Bluetooth Settings.",
        "内置的 blueutil 不可用，请重新安装 BlueMate": "Bundled blueutil is unavailable. Please reinstall BlueMate.",
        "%@失败：若是首次操作，请在系统「蓝牙」授权弹窗中点「允许」（或在 系统设置 → 隐私与安全性 → 蓝牙 中开启蓝牙管家）": "%@ failed. If this is your first action, click Allow in the Bluetooth permission prompt (or enable BlueMate in System Settings → Privacy & Security → Bluetooth).",
        "%@失败：%@": "%@ failed: %@",
        "切换蓝牙开关": "Toggle Bluetooth",
        "已取消管理员授权，蓝牙未重启": "Administrator authorization cancelled. Bluetooth was not restarted.",
        "重启蓝牙失败": "Failed to restart Bluetooth",
        "切换系统蓝牙图标失败": "Failed to toggle the system Bluetooth icon",
        "无法创建临时文件：%@": "Unable to create a temporary file: %@",
        "无法启动 %@：%@": "Unable to launch %@: %@",
        "命令执行超时：%@": "Command timed out: %@"
    ]
}
