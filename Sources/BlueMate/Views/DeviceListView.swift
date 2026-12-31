import SwiftUI

struct DeviceListView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(spacing: 12) {
            if let error = model.scanError {
                Label(error, systemImage: "exclamationmark.triangle.fill").font(.callout).foregroundStyle(.orange)
            }
            if model.devices.isEmpty && model.refreshing {
                ProgressView("正在读取设备…")
            } else if !model.powered {
                hint("蓝牙已关闭", "打开上方开关以连接设备。")
            } else if model.devices.isEmpty {
                if model.scanError == nil { hint("暂无配对设备", "在下方「系统蓝牙设置」中添加设备。") }
                else { Button("重试") { model.refresh() } }
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        section("已连接", model.devices.filter(\.connected))
                        section("未连接", model.devices.filter { !$0.connected })
                    }
                }
            }
        }
    }

    private func hint(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "dot.radiowaves.left.and.right").font(.largeTitle).foregroundStyle(.secondary)
            Text(title).font(.system(size: 12, weight: .medium))
            Text(detail).foregroundStyle(.secondary)
        }.frame(maxHeight: .infinity)
    }

    @ViewBuilder private func section(_ title: String, _ devices: [BTDevice]) -> some View {
        if !devices.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                Text("\(title)  \(devices.count)").font(.subheadline.weight(.medium)).foregroundStyle(.secondary).padding(.leading, 8)
                VStack(spacing: 0) {
                    ForEach(devices) { device in
                        if device.id != devices.first?.id { Divider().padding(.leading, 49) }
                        DeviceRow(device: device)
                    }
                }.background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
    }
}

struct DeviceRow: View {
    @EnvironmentObject var model: AppModel
    let device: BTDevice

    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: device.iconName)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(device.connected ? Color.accentColor : .secondary)
                .frame(width: 30, height: 30)
                .background((device.connected ? Color.accentColor : .secondary).opacity(0.12), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(device.name).font(.system(size: 12, weight: .medium)).lineLimit(1).truncationMode(.middle)
                if device.connected && !device.batteries.isEmpty {
                    BatteryStrip(device: device).font(.caption)
                }
                Text(device.detailText)
                    .foregroundStyle(.secondary).font(.caption).lineLimit(1)
                if device.a2dpMissingWarning {
                    Label("音乐可能无声，试试重新连接", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange).font(.caption)
                }
            }
            Spacer(minLength: 0)
            if model.busyDevices.contains(device.id) {
                ProgressView().controlSize(.small).frame(width: 52)
            } else {
                Button(device.connected ? "断开" : "连接") {
                    if device.connected && device.isHID {
                        guard confirmAction(title: "断开「\(device.name)」？", message: "断开输入设备后可能无法操作电脑。", confirmTitle: "断开") else { return }
                    }
                    model.toggle(device)
                }
                .buttonStyle(.bordered).fixedSize()
                .disabled(!model.blueutilAvailable || model.changingPower || model.restarting || model.scanError != nil)
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .help(device.name)
        .contextMenu {
            if device.isAudioDevice || Headphone.match(device.name) != nil || !device.isHID {
                Picker("连接弹窗配图", selection: Binding(
                    get: { device.overrideArt() },
                    set: { product in
                        device.setArtwork(product)
                        if model.popupStyle != .off, let art = device.artwork() { model.preview?(art.title) }
                    }
                )) {
                    Text("自动识别").tag(Headphone?.none)
                    ForEach(Headphone.allCases, id: \.self) { product in
                        Text(product.title).tag(Optional(product))
                    }
                }.pickerStyle(.menu)
            }
            Button("复制地址 · \(device.address)") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(device.address, forType: .string)
            }
        }
    }
}
