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
            .disabled(model.restarting || model.changingPower || !model.busyDevices.isEmpty)
        }
        .padding(.horizontal, 3)
    }
}

struct PreferencesView: View {
    @EnvironmentObject var model: AppModel
    @State private var showReminderHelp = false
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
                            ForEach(model.artwork.installedProducts) { product in
                                Button(product.title) { model.preview?(product) }
                            }
                        }.fixedSize().disabled(model.popupStyle == .off || model.artwork.installedProducts.isEmpty)
                    }
                    Picker(L10n.tr("连接弹窗"), selection: $model.popupStyle) {
                        ForEach(PopupStyle.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).id(model.language)
                    Text(L10n.trf("设备连接时显示 %.0f 秒。电量以系统读数为准。", ConnectionPopup.displayDuration)).font(.caption).foregroundStyle(.secondary)
                    Divider()
                    HStack(spacing: 4) {
                        Label(L10n.tr("重复连接提醒"), systemImage: "bell.badge").font(.callout.weight(.semibold))
                        Image(systemName: "questionmark.circle")
                            .foregroundStyle(.secondary)
                            .frame(width: 20, height: 20)
                            .contentShape(Rectangle())
                            .onHover { showReminderHelp = $0 }
                            .accessibilityLabel(reminderHelp)
                        Spacer()
                    }
                    .overlay(alignment: .topLeading) {
                        if showReminderHelp {
                            Text(reminderHelp)
                                .font(.caption)
                                .foregroundStyle(.primary)
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(8)
                                .frame(width: 280, alignment: .leading)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(.primary.opacity(0.12)))
                                .shadow(color: .black.opacity(0.16), radius: 6, y: 2)
                                .offset(y: 26)
                                .allowsHitTesting(false)
                                .transition(.opacity)
                        }
                    }
                    .zIndex(1)
                    .animation(.easeOut(duration: 0.12), value: showReminderHelp)
                    Picker(L10n.tr("重复连接提醒"), selection: $model.reminderMode) {
                        ForEach(ReminderMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }.labelsHidden().pickerStyle(.segmented).id(model.language)
                    .disabled(model.popupStyle == .off)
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
                        Text(L10n.trf("版本 %@", model.updater.currentVersion))
                            .foregroundStyle(.secondary).textSelection(.enabled)
                    }
                    Divider()
                    HStack(spacing: 8) {
                        Text(L10n.tr("查看更新内容并安装新版本。")).font(.caption).foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                        Button(L10n.tr("检查更新…")) { model.onShowUpdate?() }.buttonStyle(.bordered)
                    }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                VStack(spacing: 10) {
                    HStack {
                        Label(L10n.tr("素材库"), systemImage: "headphones")
                        Spacer()
                        Text(L10n.trf("已安装 %d 款", model.artwork.installedProducts.count))
                            .foregroundStyle(.secondary)
                    }
                    Divider()
                    HStack(spacing: 8) {
                        Text(L10n.tr("按需下载、更新或删除耳机配图。")).font(.caption).foregroundStyle(.secondary)
                        Spacer(minLength: 0)
                        Button(L10n.tr("管理素材…")) { model.onShowArtwork?() }.buttonStyle(.bordered)
                    }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 10) {
                    Label(L10n.tr("关于"), systemImage: "info.circle").font(.callout.weight(.semibold))
                    HStack(spacing: 10) {
                        Image(nsImage: BlueMateIcon.appIcon()).resizable().frame(width: 38, height: 38)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(L10n.tr("BlueMate 蓝牙管家")).font(.callout.weight(.semibold))
                            Text(L10n.trf("版本 %@ · MIT License", model.updater.currentVersion))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Button(L10n.tr("作者 LeoonLiang")) { open("https://github.com/LeoonLiang") }
                            .buttonStyle(.link)
                    }
                    Text(L10n.tr("原生 macOS 菜单栏蓝牙管理工具：一键连接、连接弹窗、电量显示与蓝牙修复。"))
                        .font(.caption).foregroundStyle(.secondary)
                    Divider()
                    HStack(spacing: 10) {
                        Button(L10n.tr("GitHub 仓库")) { open("https://github.com/LeoonLiang/BlueMate") }.buttonStyle(.link)
                        Button(L10n.tr("官网")) { open("https://leoonliang.github.io/BlueMate/") }.buttonStyle(.link)
                        Spacer()
                        Text("© 2026 LeoonLiang").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(12).background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
            }
        }
        .scrollIndicators(.hidden)
        .font(.callout)
        .controlSize(.small)
        .onAppear {
            model.refreshLoginStatus()
            model.refreshSystemIcon()
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            model.refreshLoginStatus()
        }
    }

    private var reminderHelp: String {
        L10n.trf("同一设备 %d 分钟内再次连接时，只更新设备列表与电量，不再重复弹窗。手动点击「连接」始终会弹出。",
                 Int(ConnectionTracker.reconnectWindow / 60))
    }

    private func open(_ string: String) {
        if let url = URL(string: string) { NSWorkspace.shared.open(url) }
    }
}
