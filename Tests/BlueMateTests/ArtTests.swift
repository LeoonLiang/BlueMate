import XCTest
@testable import BlueMate

final class ArtTests: XCTestCase {
    func testProductSelection() {
        XCTAssertEqual(Headphone.match("我的 AirPods Pro 2"), .pro)
        XCTAssertEqual(Headphone.match("AIRPODS MAX"), .max)
        XCTAssertEqual(Headphone.match("我的Airpods"), .pods)
        XCTAssertEqual(Headphone.match("HUAWEI FreeClip"), .clip)
        XCTAssertEqual(Headphone.match("HUAWEI FreeClip 2"), .clip2)
        XCTAssertNil(Headphone.match("Keyboard"))
    }

    func testManualSelectionIsPerDevice() throws {
        let suite = UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let device = BTDevice(address: "A", name: "AirPods", connected: true, minorType: "Headphones", services: [])
        let other = BTDevice(address: "B", name: device.name, connected: true, minorType: "Headphones", services: [])
        device.setArtwork(.pro, defaults: defaults)
        XCTAssertEqual(device.artwork(defaults: defaults), .pro)
        XCTAssertEqual(other.artwork(defaults: defaults), .pods)
        device.setArtwork(nil, defaults: defaults)
        XCTAssertEqual(device.artwork(defaults: defaults), .pods)
    }

    func testFreeClipPlaysFullSequence() {
        let frames = Headphone.clip.frames()
        XCTAssertEqual(frames.count, 61)
        XCTAssertTrue(frames.allSatisfy { $0.width == 360 && $0.height == 360 })
    }

    func testSequencesDecode() {
        for model in Headphone.allCases {
            let frames = model.frames()
            XCTAssertEqual(frames.count, model.animated ? 61 : 1, model.rawValue)
            XCTAssertTrue(frames.allSatisfy { $0.width > 100 && $0.height > 100 })
        }
    }
}
