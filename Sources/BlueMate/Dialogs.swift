import AppKit

@MainActor
func confirmAction(title: String, message: String, confirmTitle: String) -> Bool {
    NSApp.activate(ignoringOtherApps: true)
    let alert = NSAlert()
    alert.messageText = title
    alert.informativeText = message
    alert.alertStyle = .warning
    alert.addButton(withTitle: confirmTitle)
    alert.addButton(withTitle: "取消")
    return alert.runModal() == .alertFirstButtonReturn
}
