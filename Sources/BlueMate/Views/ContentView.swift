import SwiftUI
import ServiceManagement

struct ContentView: View {
    static let panelSize = CGSize(width: 344, height: 432)

    @EnvironmentObject var model: AppModel
    @State private var showingSettings = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                if showingSettings {
                    VStack(spacing: 12) {
                        HStack(spacing: 10) {
                            Button { showingSettings = false } label: {
                                Image(systemName: "chevron.left").font(.callout.weight(.semibold))
                                    .frame(width: 22, height: 24)
                            }
                            .help(L10n.tr("返回设备")).accessibilityLabel(L10n.tr("返回设备"))
                            .keyboardShortcut("[")
                            Text(L10n.tr("BlueMate 设置")).font(.system(size: 14, weight: .semibold))
                            Spacer()
                        }.frame(height: 32)
                        PreferencesView()
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing).combined(with: .opacity))
                } else {
                    VStack(spacing: 12) {
                        deviceHeader
                        DeviceListView().frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .leading).combined(with: .opacity))
                }
            }
            .clipped()
            .animation(.easeInOut(duration: 0.22), value: showingSettings)
            if let banner = model.banner {
                Label(banner.text, systemImage: banner.isError ? "exclamationmark.triangle.fill" : "info.circle.fill")
                    .foregroundStyle(banner.isError ? Color.red : Color.primary)
                    .font(.callout).lineLimit(4).textSelection(.enabled)
            } else if !model.blueutilAvailable {
                Text(L10n.tr("连接和开关蓝牙需要安装 blueutil。请运行 brew install blueutil"))
                    .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
            }
            Divider()
            HStack {
                Button(L10n.tr("系统蓝牙设置…")) {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.link)
                Spacer()
                if showingSettings {
                    Button(L10n.tr("退出 BlueMate")) { NSApp.terminate(nil) }.keyboardShortcut("q")
                } else {
                    Button { model.refresh() } label: { Image(systemName: "arrow.clockwise") }
                        .disabled(model.refreshing).help(L10n.tr("刷新设备")).keyboardShortcut("r")
                }
            }
            .frame(height: 22)
        }
        .font(.callout)
        .controlSize(.small)
        .padding(14)
        .frame(width: Self.panelSize.width, height: Self.panelSize.height)
        .onDisappear { showingSettings = false }
    }

    private var deviceHeader: some View {
        HStack(spacing: 9) {
            Image(nsImage: BlueMateIcon.make()).resizable().frame(width: 14, height: 14)
                .foregroundStyle(.white).frame(width: 26, height: 26)
                .background(model.powered ? Color.accentColor.gradient : Color.gray.gradient, in: Circle())
            Text(L10n.tr("蓝牙")).font(.system(size: 15, weight: .semibold)).foregroundStyle(.primary)
            Spacer()
            Button { showingSettings = true } label: {
                Image(systemName: "gearshape").font(.system(size: 14)).frame(width: 26, height: 26)
            }
            .buttonStyle(.plain).help(L10n.tr("BlueMate 设置")).accessibilityLabel(L10n.tr("BlueMate 设置"))
            .keyboardShortcut(",")
            if model.changingPower || model.restarting {
                ProgressView().controlSize(.small)
            }
            Toggle(L10n.tr("蓝牙开关"), isOn: Binding(get: { model.powered }, set: { on in
                if on || confirmAction(title: L10n.tr("关闭蓝牙？"),
                                       message: L10n.tr("所有蓝牙设备都会断开，包括键盘和鼠标。"),
                                       confirmTitle: L10n.tr("关闭蓝牙")) {
                    model.setPower(on)
                }
            }))
            .toggleStyle(.switch).labelsHidden()
            .disabled(!model.blueutilAvailable || model.restarting || model.changingPower || !model.busyDevices.isEmpty)
        }
        .padding(.horizontal, 3)
    }
}

struct PreferencesView: View {
    @EnvironmentObject var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 10) {
                    Label(L10n.tr("语言"), systemImage: "globe").font(.callout.weight(.semibold))
                    Picker(L10n.tr("语言"), selection: $model.language) {
                        ForEach(AppLanguage.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).id(model.language)
                    Divider()
                    Label(L10n.tr("外观"), systemImage: "circle.lefthalf.filled").font(.callout.weight(.semibold))
                    Picker(L10n.tr("外观"), selection: $model.theme) {
                        ForEach(Theme.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).id(model.language)
                    Divider()
                    HStack {
                        Label(L10n.tr("连接弹窗"), systemImage: "rectangle.on.rectangle").font(.callout.weight(.semibold))
                        Spacer()
                        Menu(L10n.tr("预览")) {
                            ForEach(Headphone.allCases, id: \.self) { product in
                                Button(product.title) { model.preview?(product.title) }
                            }
                        }.fixedSize().disabled(model.popupStyle == .off)
                    }
                    Picker(L10n.tr("连接弹窗"), selection: $model.popupStyle) {
                        ForEach(PopupStyle.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).id(model.language)
                    Text(L10n.tr("设备连接时显示 4 秒。电量以系统读数为准。")).font(.caption).foregroundStyle(.secondary)
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                VStack(spacing: 10) {
                    HStack {
                        Label(L10n.tr("登录时自动启动"), systemImage: "power")
                        Spacer()
                        if model.loginStatus == .requiresApproval {
                            Button(L10n.tr("前往系统设置…")) { SMAppService.openSystemSettingsLoginItems() }
                                .help(L10n.tr("请在登录项中允许 BlueMate"))
                        } else {
                            Toggle(L10n.tr("登录时自动启动"), isOn: Binding(
                                get: { model.loginStatus == .enabled },
                                set: model.setLoginEnabled
                            )).labelsHidden().toggleStyle(.switch)
                        }
                    }
                    Divider()
                    HStack {
                        Label(L10n.tr("系统蓝牙菜单栏图标"), systemImage: "menubar.rectangle")
                        Spacer()
                        Toggle(L10n.tr("显示系统蓝牙菜单栏图标"), isOn: Binding(get: { model.systemBluetoothIconVisible }, set: { _ in
                            model.toggleSystemBluetoothIcon()
                        })).labelsHidden().toggleStyle(.switch).controlSize(.small)
                    }
                    Divider()
                    HStack {
                        Label(L10n.tr("连接故障排查"), systemImage: "arrow.triangle.2.circlepath")
                        Spacer()
                        Button(L10n.tr("重启蓝牙…")) {
                            if confirmAction(title: L10n.tr("重启蓝牙服务？"),
                                             message: L10n.tr("所有设备会短暂断开，随后尝试自动重连。此操作需要管理员授权。"),
                                             confirmTitle: L10n.tr("重启蓝牙")) {
                                model.restartBluetooth()
                            }
                        }.disabled(model.restarting || model.changingPower || !model.busyDevices.isEmpty)
                    }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                VStack(spacing: 10) {
                    HStack {
                        Label(L10n.tr("软件更新"), systemImage: "arrow.down.circle")
                        Spacer()
                        Text(L10n.trf("版本 %@（%@）", model.updater.currentVersion, model.updater.currentBuild))
                            .foregroundStyle(.secondary).textSelection(.enabled)
                    }
                    Divider()
                    HStack(spacing: 8) {
                        updateStatus
                        Spacer(minLength: 0)
                        updateButton
                    }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .scrollIndicators(.hidden)
        .font(.callout)
        .controlSize(.small)
        .onAppear { model.refreshLoginStatus() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshLoginStatus()
        }
    }

    @ViewBuilder private var updateStatus: some View {
        switch model.updater.state {
        case .idle:
            Text(L10n.tr("从 GitHub 检查新版本并自动安装。")).font(.caption).foregroundStyle(.secondary)
        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L10n.tr("正在检查…"))
            }
        case .upToDate:
            Label(L10n.tr("已是最新版本"), systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.caption)
        case .available(let version, _):
            Label(L10n.trf("发现新版本 %@", version), systemImage: "sparkles").font(.callout.weight(.medium))
        case .downloading(let progress):
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(progress.map { L10n.trf("正在下载 %d%%", Int($0 * 100)) } ?? L10n.tr("正在下载…"))
            }
        case .installing:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L10n.tr("正在安装并重启…"))
            }
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red).font(.caption).lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var updateButton: some View {
        switch model.updater.state {
        case .available:
            Button(L10n.tr("下载并更新")) { model.updater.install() }.buttonStyle(.borderedProminent)
        case .checking, .downloading, .installing:
            EmptyView()
        default:
            Button(L10n.tr("检查更新")) { model.updater.check() }.buttonStyle(.bordered)
        }
    }
}
