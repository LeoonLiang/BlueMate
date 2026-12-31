import AppKit
import SwiftUI

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    static let statusItemName = "BlueMate"
    /// 系统蓝牙图标在菜单栏的排序位置（com.apple.controlcenter 里 "NSStatusItem Preferred Position Bluetooth" = 269）
    static let defaultPreferredPosition = 269

    private var statusItem: NSStatusItem?
    private let popover = NSPopover()
    private let model = AppModel()
    private var outsideClickMonitor: Any?
    private lazy var monitor = ConnectionMonitor(model: model)
    private let popup = ConnectionPopup()
    private var panelTheme: PanelTheme?
    private var timer: Timer?
    private var visibleTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        model.onStyleChange = { [weak self] style in
            self?.popup.clear()
            self?.monitor.setEnabled(style != .off)
        }
        model.onScan = { [weak self] devices, added in
            guard let self, model.popupStyle != .off else { return }
            monitor.watch(devices)
            popup.update(devices, added: added, style: model.popupStyle)
        }
        model.preview = { [weak self] name in
            guard let self else { return }
            popup.preview(style: model.popupStyle, name: name)
        }
        monitor.setEnabled(model.popupStyle != .off)
        model.refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 45, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.popover.isShown, self.model.popupStyle != .off else { return }
                self.model.refresh()
            }
        }
        timer?.tolerance = 5
        let positionKey = "NSStatusItem Preferred Position \(Self.statusItemName)"
        if UserDefaults.standard.object(forKey: positionKey) == nil {
            UserDefaults.standard.set(Self.defaultPreferredPosition, forKey: positionKey)
        }

        let item = NSStatusBar.system.statusItem(withLength: 32)
        item.autosaveName = Self.statusItemName
        if let button = item.button {
            button.image = BlueMateIcon.make()
            button.imagePosition = .imageOnly
            button.toolTip = L10n.tr("蓝牙管家")
            button.target = self
            button.action = #selector(togglePopover(_:))
        }
        statusItem = item

        popover.behavior = .transient
        popover.animates = false
        popover.delegate = self
        popover.contentSize = ContentView.panelSize
        let root = ContentView()
            .environmentObject(model)
        popover.contentViewController = NSHostingController(rootView: root)
        panelTheme = PanelTheme(model: model, popover: popover, popup: popup)
    }

    @objc private func togglePopover(_ sender: Any?) {
        guard let button = statusItem?.button else { return }
        if popover.isShown {
            closePopover()
            return
        }
        model.refresh()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
        startOutsideClickMonitor()
        visibleTimer?.invalidate()
        visibleTimer = Timer.scheduledTimer(withTimeInterval: 6, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.model.poll() }
        }
        visibleTimer?.tolerance = 1.5
    }

    /// `.transient` 捕捉不到菜单栏其他状态项（Wi-Fi 等）上的点击，需要全局监听鼠标按下手动收起
    private func startOutsideClickMonitor() {
        removeOutsideClickMonitor()
        outsideClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in
                self?.closePopover()
            }
        }
    }

    private func removeOutsideClickMonitor() {
        if let monitor = outsideClickMonitor {
            NSEvent.removeMonitor(monitor)
            outsideClickMonitor = nil
        }
    }

    private func closePopover() {
        removeOutsideClickMonitor()
        if popover.isShown {
            popover.performClose(nil)
        }
    }
}

extension AppDelegate: NSPopoverDelegate {
    func popoverDidClose(_ notification: Notification) {
        visibleTimer?.invalidate()
        visibleTimer = nil
        removeOutsideClickMonitor()
    }
}
