import AppKit
import ServiceManagement

enum LoginAction {
    case none, register, unregister, approval

    static func resolve(_ status: SMAppService.Status, enable: Bool) -> Self {
        if enable {
            if status == .enabled { return .none }
            if status == .requiresApproval { return .approval }
            return .register
        }
        return status == .enabled || status == .requiresApproval ? .unregister : .none
    }

    static func setEnabled(_ enabled: Bool) throws {
        let service = SMAppService.mainApp
        switch resolve(service.status, enable: enabled) {
        case .register: try service.register()
        case .unregister: try service.unregister()
        case .none, .approval: break
        }
    }
}

/// Menu bar popovers can inherit the status item's appearance instead of the app's.
@MainActor
final class PanelTheme {
    private let popover: NSPopover
    private let popup: ConnectionPopup
    private var observer: NSKeyValueObservation?

    init(model: AppModel, popover: NSPopover, popup: ConnectionPopup) {
        self.popover = popover
        self.popup = popup
        model.onThemeChange = { [weak self] theme in self?.apply(theme) }
        apply(model.theme)
        observer = NSApp.observe(\.effectiveAppearance) { [weak self, weak model] _, _ in
            Task { @MainActor in
                guard model?.theme == .system else { return }
                self?.updatePanels(NSApp.effectiveAppearance)
            }
        }
    }

    private func apply(_ theme: Theme) {
        NSApp.appearance = theme.appearance
        updatePanels(theme.appearance ?? NSApp.effectiveAppearance)
    }

    private func updatePanels(_ appearance: NSAppearance) {
        popover.appearance = appearance
        popover.contentViewController?.view.appearance = appearance
        popup.appearance = appearance
    }
}
