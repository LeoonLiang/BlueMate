import XCTest
import AppKit
@testable import BlueMate

final class ConnectionTests: XCTestCase {
    override func setUp() {
        super.setUp()
        L10n.language = .zh
    }

    override func tearDown() {
        L10n.language = .system
        super.tearDown()
    }

    func testTrackerSkipsShortReconnectsAndAlwaysMode() {
        let start = Date(timeIntervalSince1970: 1_000)
        var tracker = ConnectionTracker()
        XCTAssertEqual(tracker.update(["A"], now: start), [])
        XCTAssertEqual(tracker.update(["A", "B", "C"], now: start.addingTimeInterval(1)), ["B", "C"])
        XCTAssertEqual(tracker.update(["C", "B", "A"], now: start.addingTimeInterval(2)), [])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(3)), [])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(10)), [])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(11)), [])
        XCTAssertEqual(tracker.update(["A"], mode: .always, now: start.addingTimeInterval(12)), ["A"])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(13)), [])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(400)), ["A"])
    }

    func testManualConnectAlwaysRemindsWithinWindow() {
        let start = Date(timeIntervalSince1970: 1_000)
        var tracker = ConnectionTracker()
        XCTAssertEqual(tracker.update([], now: start), [])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(1)), ["A"])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(2)), [])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(3)), [])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(4)), [])
        tracker.force("A")
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(5)), ["A"])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(6)), [])
        tracker.force("A")
        tracker.cancelForce("A")
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(7)), [])
    }

    func testLongSessionThenQuickReconnectIsSkipped() {
        let start = Date(timeIntervalSince1970: 1_000)
        var tracker = ConnectionTracker()
        _ = tracker.update([], now: start)
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(1)), ["A"])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(3_600)), [])
        XCTAssertEqual(tracker.update([], now: start.addingTimeInterval(3_605)), [])
        XCTAssertEqual(tracker.update(["A"], now: start.addingTimeInterval(3_615)), [])
    }

    func testBatteryAndAirPods() throws {
        let data = Data(#"""
        {"SPBluetoothDataType":[{"device_connected":[{"AirPods Pro":{
        "device_address":"aa-bb","device_minorType":"Headphones",
        "device_batteryLevelLeft":"0%","device_batteryLevelRight":"82 %",
        "device_batteryLevelCase":"101%","device_batteryLevelMain":"90%"}}],
        "device_not_connected":[{"Other":{"device_address":"aa:bb"}}]}]}
        """#.utf8)
        let scan = BluetoothService.parseScan(data)
        XCTAssertEqual(scan.devices.count, 1)
        let device = try XCTUnwrap(scan.devices.first)
        XCTAssertEqual(device.batteries.map(\.percent), [0,82])
        XCTAssertEqual(device.iconName, "airpodspro")
    }

    func testMissingControllerIsNotAValidEmptyScan() {
        XCTAssertNotNil(BluetoothService.parseScan(Data(#"{"SPBluetoothDataType":[{}]}"#.utf8)).errorMessage)
    }

    func testOptionalTelemetryCannotBreakScan() throws {
        let scan = BluetoothService.parseScan(Data(#"""
        {"SPBluetoothDataType":[{"device_connected":[
        {"Mouse":{"device_address":"01","device_batteryLevelMain":23}},
        {"Keyboard":{"device_address":"02","device_batteryLevelMain":false}}
        ]}]}
        """#.utf8))
        XCTAssertNil(scan.errorMessage)
        XCTAssertEqual(scan.devices.count, 2)
        XCTAssertEqual(scan.devices.flatMap(\.batteries).map(\.percent), [23])
    }

    func testAudioDescriptionUsesKnownCapabilitiesOnly() {
        var device = BTDevice(address: "A", name: "Pods", connected: true, minorType: "Headphones",
                              services: ["A2DP", "HFP", "AVRCP"])
        XCTAssertEqual(device.detailText, "音乐和通话")
        device.services = ["A2DP"]
        XCTAssertEqual(device.detailText, "音乐播放")
        device.services = ["HFP"]
        XCTAssertEqual(device.detailText, "语音通话")
        XCTAssertTrue(device.a2dpMissingWarning)
        device.services = []
        XCTAssertEqual(device.detailText, "耳机")
        XCTAssertFalse(device.a2dpMissingWarning)
        device.services = ["HFP"]
        device.connected = false
        XCTAssertEqual(device.detailText, "耳机")
        XCTAssertFalse(device.a2dpMissingWarning)
    }

    func testNonAudioDevicesShowType() {
        var device = BTDevice(address: "A", name: "Input", connected: true, minorType: "Keyboard", services: ["HID"])
        XCTAssertEqual(device.detailText, "键盘")
        device.minorType = "Trackpad"
        XCTAssertEqual(device.detailText, "触控板")
        device.minorType = "Unknown"
        XCTAssertEqual(device.detailText, "蓝牙设备")
    }

    func testAppearance() {
        XCTAssertNil(Theme.system.appearance)
        XCTAssertEqual(Theme.light.appearance?.name, .aqua)
        XCTAssertEqual(Theme.dark.appearance?.name, .darkAqua)
    }

    func testLanguageResolutionAndEnglishStrings() {
        XCTAssertEqual(AppLanguage.zh.resolved, "zh")
        XCTAssertEqual(AppLanguage.en.resolved, "en")
        XCTAssertTrue(["zh", "en"].contains(AppLanguage.system.resolved))

        L10n.language = .en
        XCTAssertEqual(L10n.tr("蓝牙"), "BlueMate")
        XCTAssertEqual(L10n.tr("蓝牙开关"), "Bluetooth")
        XCTAssertEqual(Theme.system.title, "System")
        XCTAssertEqual(PopupStyle.compact.title, "Top-Right Capsule")
        XCTAssertEqual(L10n.trf("版本 %@（%@）", "1.0.1", "2"), "Version 1.0.1 (2)")
        XCTAssertEqual(L10n.trf("正在下载 %d%%", 42), "Downloading 42%")
        XCTAssertEqual(L10n.trf("断开「%@」？", "AirPods"), "Disconnect “AirPods”?")

        var device = BTDevice(address: "A", name: "Pods", connected: true, minorType: "Headphones",
                              services: ["A2DP", "HFP"])
        XCTAssertEqual(device.detailText, "Music & Calls")
        device.services = ["A2DP"]
        XCTAssertEqual(device.detailText, "Music Playback")
        device.minorType = "Keyboard"
        XCTAssertEqual(device.detailText, "Keyboard")

        L10n.language = .zh
        XCTAssertEqual(Theme.system.title, "跟随系统")
        XCTAssertEqual(device.detailText, "键盘")
    }
}
