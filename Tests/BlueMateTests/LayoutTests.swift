import SwiftUI
import XCTest
@testable import BlueMate

final class LayoutTests: XCTestCase {
    @MainActor func testPopupQueueAndDisconnect() throws {
        _ = NSApplication.shared
        guard NSScreen.main != nil else { throw XCTSkip("No display") }
        let popup = ConnectionPopup(artwork: ArtworkStore())
        defer { popup.clear() }
        let first = BTDevice(address: "A", name: "测试耳机", connected: true, minorType: "Headphones", services: [])
        let second = BTDevice(address: "B", name: "测试键盘", connected: true, minorType: "Keyboard", services: [])
        let existing = NSApp.windows
        popup.update([first, second], added: ["A","B"], style: .compact)
        let panel = try XCTUnwrap(NSApp.windows.first { !existing.contains($0) && $0 is NSPanel && $0.isVisible })
        XCTAssertTrue(panel.styleMask.contains(.nonactivatingPanel))
        XCTAssertEqual(panel.frame.size, CGSize(width: 342, height: 78))
        let visible = try XCTUnwrap(NSScreen.main).visibleFrame
        XCTAssertEqual(panel.frame.maxX, visible.maxX - 16, accuracy: 1.5)
        XCTAssertEqual(panel.frame.maxY, visible.maxY - 16, accuracy: 1.5)
        let host = panel.contentView
        var charged = first
        charged.batteries = [try XCTUnwrap(Battery("", "84%"))]
        popup.update([charged, second], added: [], style: .compact)
        XCTAssertTrue(panel.contentView === host, "Battery changes must not restart the animation")
        popup.update([second], added: [], style: .compact)
        XCTAssertFalse(panel.isVisible)
        let next = try XCTUnwrap(NSApp.windows.first { !existing.contains($0) && $0 is NSPanel && $0.isVisible })
        popup.update([], added: [], style: .compact)
        XCTAssertFalse(next.isVisible)
    }

    @MainActor func testAnimatedPresentation() async throws {
        _ = NSApplication.shared
        guard NSScreen.main != nil else { throw XCTSkip("No display") }
        let existing = NSApp.windows
        let store = ArtworkStore()
        let popup = ConnectionPopup(artwork: store)
        defer { popup.clear() }
        let product = try XCTUnwrap(store.product(id: "airpods-pro"))
        popup.preview(style: .card, product: product)
        let panel = try XCTUnwrap(NSApp.windows.first { !existing.contains($0) && $0 is NSPanel && $0.isVisible })
        func productLayer(_ layer: CALayer) -> CALayer? {
            if layer.animation(forKey: "opening") != nil { return layer }
            return layer.sublayers?.compactMap(productLayer).first
        }
        try await Task.sleep(for: .milliseconds(650))
        if !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
            let root = try XCTUnwrap(panel.contentView?.layer)
            let art = try XCTUnwrap(productLayer(root))
            XCTAssertGreaterThan(art.bounds.width, 120)
            XCTAssertNotNil(art.contents)
            XCTAssertEqual((art.animation(forKey: "opening") as? CAKeyframeAnimation)?.values?.count, 61)
        }
        try await Task.sleep(for: .seconds(3.9))
        XCTAssertFalse(panel.isVisible)
    }

    @MainActor func testLayouts() throws {
        _ = NSApplication.shared
        let model = AppModel()
        let pods = BTDevice(address: "01", name: "AirPods Pro", connected: true, minorType: "Headphones", services: ["A2DP","HFP","AVRCP"], batteries: [Battery("左","82"),Battery("右","79"),Battery("盒","65")].compactMap { $0 })
        model.devices = [pods,
            BTDevice(address: "02", name: "Magic Keyboard", connected: true, minorType: "Keyboard", services: ["HID"]),
            BTDevice(address: "03", name: "Leon 的 AirPods Max（办公室专用耳机）", connected: false, minorType: "Headphones", services: []),
            BTDevice(address: "04", name: "iPhone", connected: false, minorType: "Phone", services: []),
            BTDevice(address: "05", name: "Magic Mouse", connected: false, minorType: "Mouse", services: [])]
        let savedLanguage = UserDefaults.standard.object(forKey: "language")
        let originalLanguage = L10n.language
        defer {
            if let savedLanguage { UserDefaults.standard.set(savedLanguage, forKey: "language") }
            else { UserDefaults.standard.removeObject(forKey: "language") }
            L10n.language = originalLanguage
        }
        for language in [AppLanguage.zh, .en] {
            model.language = language
            let suffix = language == .zh ? "" : "-en"
            let artworkProduct = model.artwork.product(id: "airpods-pro")
            let artworkURL = artworkProduct.flatMap { model.artwork.fileURL(for: $0) }
            for dark in [true, false] {
                let main = ContentView().environmentObject(model)
                try render(main, "devices\(suffix)", 344, 432, dark)
                try render(PreferencesView().environmentObject(model).frame(width: 316, height: 440), "settings\(suffix)", 316, 440, dark)
                try render(PreferencesView().environmentObject(model).frame(width: 316, height: 760), "settings-full\(suffix)", 316, 760, dark)
                try render(UpdateDialogView().environmentObject(model), "update\(suffix)", 440, 430, dark)
                try render(ArtworkDialogView().environmentObject(model), "artwork\(suffix)", 440, 520, dark)
                try render(ConnectionView(device: pods, product: artworkProduct, artURL: artworkURL, compact: false, preview: false, close: {}), "card\(suffix)", 338, 318, dark)
                try render(ConnectionView(device: pods, product: artworkProduct, artURL: artworkURL, compact: true, preview: false, close: {}), "compact\(suffix)", 342, 78, dark)
            }
        }
    }

    @MainActor func testAppIcon() throws {
        let icon = BlueMateIcon.appIcon()
        XCTAssertEqual(icon.size, NSSize(width: 128, height: 128))
        XCTAssertFalse(icon.isTemplate)
        if let directory = ProcessInfo.processInfo.environment["BLUEMATE_RENDER_DIR"] {
            let rep = try XCTUnwrap(icon.tiffRepresentation.flatMap { NSBitmapImageRep(data: $0) })
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: directory + "/appicon.png"))
        }
    }

    @MainActor func testLanguageSwitchesLive() throws {
        _ = NSApplication.shared
        let savedLanguage = UserDefaults.standard.object(forKey: "language")
        let originalLanguage = L10n.language
        defer {
            if let savedLanguage { UserDefaults.standard.set(savedLanguage, forKey: "language") }
            else { UserDefaults.standard.removeObject(forKey: "language") }
            L10n.language = originalLanguage
        }
        func bitmap(_ view: NSView) throws -> Data {
            let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: rep)
            return try XCTUnwrap(rep.representation(using: .png, properties: [:]))
        }
        let size = NSSize(width: 316, height: 460)
        let model = AppModel()
        model.language = .zh
        let live = NSHostingView(rootView: PreferencesView().environmentObject(model).frame(width: size.width, height: size.height))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = live
        live.layoutSubtreeIfNeeded()
        model.language = .en
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        live.layoutSubtreeIfNeeded()

        let freshModel = AppModel()
        freshModel.language = .en
        let fresh = NSHostingView(rootView: PreferencesView().environmentObject(freshModel).frame(width: size.width, height: size.height))
        let freshWindow = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        freshWindow.contentView = fresh
        fresh.layoutSubtreeIfNeeded()
        XCTAssertEqual(try bitmap(live), try bitmap(fresh), "Switching language must refresh picker labels immediately")
    }

    @MainActor private func render<V: View>(_ view: V, _ name: String, _ width: CGFloat, _ height: CGFloat, _ dark: Bool) throws {
        let host = NSHostingView(rootView: view)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: width, height: height), styleMask: .borderless, backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        XCTAssertEqual(host.fittingSize, NSSize(width: width, height: height), name)
        if let directory = ProcessInfo.processInfo.environment["BLUEMATE_RENDER_DIR"] {
            let rep = try XCTUnwrap(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: rep)
            try rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: directory + "/\(name)-\(dark).png"))
        }
    }
}
