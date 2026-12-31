import XCTest
import AppKit
@testable import BlueMate

final class ConnectionTests: XCTestCase {
    func testOnlyNewConnectionsAndReconnects() {
        var tracker = ConnectionTracker()
        XCTAssertEqual(tracker.update(["A"]), [])
        XCTAssertEqual(tracker.update(["A","B","C"]), ["B","C"])
        XCTAssertEqual(tracker.update(["C","B","A"]), [])
        XCTAssertEqual(tracker.update([]), [])
        XCTAssertEqual(tracker.update(["A"]), ["A"])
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
}
