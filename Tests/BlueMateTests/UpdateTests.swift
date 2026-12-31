import XCTest
@testable import BlueMate

final class UpdateTests: XCTestCase {
    private func release(_ tag: String, _ names: [String]) throws -> GitHubRelease {
        let data = try JSONSerialization.data(withJSONObject: [
            "tag_name": tag, "assets": names.map { ["name": $0] },
            "draft": false, "prerelease": false
        ])
        return try JSONDecoder().decode(GitHubRelease.self, from: data)
    }

    func testNumericVersionAndArchitecture() throws {
        let latest = try release("v1.10.0", ["BlueMate-Intel.zip", "BlueMate-Apple-Silicon.zip"])
        XCTAssertEqual(try latest.download(after: "1.9.9", arm: true)?.url.lastPathComponent, "BlueMate-Apple-Silicon.zip")
        XCTAssertEqual(try latest.download(after: "1.9.9", arm: false)?.url.lastPathComponent, "BlueMate-Intel.zip")
        XCTAssertNil(try latest.download(after: "1.10.0", arm: true))
        XCTAssertNil(try latest.download(after: "2.0.0", arm: false))
    }

    func testNeverOfferInvalidOrMissingAsset() throws {
        let invalid = try release("v1.2.3-beta", ["BlueMate-Intel.zip"])
        XCTAssertThrowsError(try invalid.download(after: "1.0.0", arm: false))
        let missing = try release("v1.2.3", ["BlueMate-Intel.zip"])
        XCTAssertThrowsError(try missing.download(after: "1.0.0", arm: true))
    }

    func testSkipsDraftPrereleaseAndAcceptsVPrefixedCurrent() throws {
        let data = try JSONSerialization.data(withJSONObject: [
            "tag_name": "v1.2.3", "assets": [["name": "BlueMate-Intel.zip"]], "draft": true, "prerelease": false
        ])
        let draft = try JSONDecoder().decode(GitHubRelease.self, from: data)
        XCTAssertNil(try draft.download(after: "1.0.0", arm: false))
        let pre = try release("v1.2.3", ["BlueMate-Intel.zip"]).withPrerelease()
        XCTAssertNil(try pre.download(after: "1.0.0", arm: false))
        XCTAssertNil(try release("v1.2.3", ["BlueMate-Intel.zip"]).download(after: "v1.2.3", arm: false))
        XCTAssertThrowsError(try release("v1.2.3", ["BlueMate-Intel.zip"]).download(after: "1.0", arm: false))
    }

    func testCurrentVersionComesFromRepoInfoPlist() {
        XCTAssertNotEqual(GitHubUpdate.currentVersion, "0.0.0")
        XCTAssertNotNil(GitHubUpdate.currentVersion.range(of: #"^\d+\.\d+\.\d+$"#, options: .regularExpression))
        XCTAssertNotEqual(GitHubUpdate.currentBuild, "0")
    }

    func testDownloadURLFallsBackToReleasePath() throws {
        let release = try release("v1.10.0", ["BlueMate-Apple-Silicon.zip"])
        let artifact = try XCTUnwrap(try release.download(after: "1.9.9", arm: true))
        XCTAssertEqual(artifact.url.absoluteString, "https://github.com/LeoonLiang/BlueMate/releases/download/v1.10.0/BlueMate-Apple-Silicon.zip")
        XCTAssertNil(artifact.digest)
    }

    func testDigestParsingAndSHA256() throws {
        let hex = String(repeating: "a", count: 64)
        let data = try JSONSerialization.data(withJSONObject: [
            "tag_name": "v1.10.0",
            "assets": [["name": "BlueMate-Apple-Silicon.zip", "digest": "sha256:\(hex)"]],
            "draft": false, "prerelease": false
        ])
        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
        let artifact = try XCTUnwrap(try release.download(after: "1.9.9", arm: true))
        XCTAssertEqual(GitHubUpdate.expectedSHA256(from: artifact.digest), hex)
        XCTAssertNil(GitHubUpdate.expectedSHA256(from: "md5:\(hex)"))
        XCTAssertNil(GitHubUpdate.expectedSHA256(from: "sha256:xyz"))
        XCTAssertNil(GitHubUpdate.expectedSHA256(from: nil))

        let file = FileManager.default.temporaryDirectory.appendingPathComponent("bm-sha-\(UUID().uuidString)")
        try Data("hello".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertEqual(try GitHubUpdate.sha256Hex(of: file), "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824")
    }

    func testReleaseBodyDecodes() throws {
        let data = try JSONSerialization.data(withJSONObject: [
            "tag_name": "v1.2.3", "assets": [], "draft": false, "prerelease": false,
            "body": "### 优化\n- 修复了弹窗问题"
        ])
        let decoded = try JSONDecoder().decode(GitHubRelease.self, from: data)
        XCTAssertEqual(decoded.body, "### 优化\n- 修复了弹窗问题")
        XCTAssertNil(try release("v1.2.3", []).body)
    }

    func testReleaseNotesFormatting() {
        let text = ReleaseNotesFormatter.attributed("### 优化\n- 修复了**弹窗**问题\n- 查看 [链接](https://example.com)")
        let plain = String(text.characters)
        XCTAssertTrue(plain.contains("优化"))
        XCTAssertTrue(plain.contains("• 修复了弹窗问题"))
        XCTAssertTrue(plain.contains("• 查看 链接"))
    }
}

private extension GitHubRelease {
    func withPrerelease() -> GitHubRelease {
        let data = try! JSONSerialization.data(withJSONObject: [
            "tag_name": tagName, "assets": assets.map { ["name": $0.name] }, "draft": false, "prerelease": true
        ])
        return try! JSONDecoder().decode(GitHubRelease.self, from: data)
    }
}
