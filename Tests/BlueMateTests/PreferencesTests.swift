import SwiftUI
import XCTest
import ServiceManagement
@testable import BlueMate

final class PreferencesTests: XCTestCase {
    func testLoginActionRespectsSystemApproval() {
        XCTAssertEqual(LoginAction.resolve(.enabled, enable: true), .none)
        XCTAssertEqual(LoginAction.resolve(.notRegistered, enable: true), .register)
        XCTAssertEqual(LoginAction.resolve(.enabled, enable: false), .unregister)
        XCTAssertEqual(LoginAction.resolve(.requiresApproval, enable: true), .approval)
        XCTAssertEqual(LoginAction.resolve(.notRegistered, enable: false), .none)
    }

    @MainActor func testThemeChangesWhilePopoverOpen() async throws {
        _ = NSApplication.shared
        guard NSScreen.main != nil else { throw XCTSkip("No display") }
        let appAppearance = NSApp.appearance
        let saved = UserDefaults.standard.object(forKey: "theme")
        let model = AppModel()
        let popover = NSPopover()
        popover.animates = false
        let anchor = NSWindow(contentRect: NSRect(x: 220, y: 420, width: 32, height: 24), styleMask: .borderless, backing: .buffered, defer: false)
        let host = NSHostingController(rootView: PreferencesView().environmentObject(model).frame(width: 316, height: 312))
        popover.contentViewController = host
        let popup = ConnectionPopup(artwork: model.artwork)
        let binding = PanelTheme(model: model, popover: popover, popup: popup)
        defer {
            withExtendedLifetime(binding) {}
            popup.clear()
            popover.close()
            anchor.orderOut(nil)
            UserDefaults.standard.set(saved, forKey: "theme")
            NSApp.appearance = appAppearance
        }
        anchor.appearance = .init(named: .aqua)
        anchor.orderFrontRegardless()
        let view = try XCTUnwrap(anchor.contentView)
        popover.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
        let existing = NSApp.windows
        let product = try XCTUnwrap(model.artwork.product(id: "airpods-pro"))
        popup.preview(style: .compact, product: product)
        let panel = try XCTUnwrap(NSApp.windows.first { !existing.contains($0) && $0 is NSPanel && $0.isVisible })
        for theme in [Theme.dark, .light, .system] {
            model.theme = theme
            try await Task.sleep(for: .milliseconds(100))
            let expected = NSApp.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua])
            XCTAssertEqual(host.view.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), expected)
            XCTAssertEqual(panel.effectiveAppearance.bestMatch(from: [.aqua, .darkAqua]), expected)
            XCTAssertEqual(popover.appearance?.bestMatch(from: [.aqua, .darkAqua]), expected)
            XCTAssertEqual(NSApp.appearance?.name, theme.appearance?.name)
            XCTAssertEqual(AppModel().theme, theme)
        }
    }
}
