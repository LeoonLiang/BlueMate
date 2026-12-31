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
        XCTAssertEqual(try latest.download(after: "1.9.9", arm: true)?.lastPathComponent, "BlueMate-Apple-Silicon.zip")
        XCTAssertEqual(try latest.download(after: "1.9.9", arm: false)?.lastPathComponent, "BlueMate-Intel.zip")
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
        let url = try XCTUnwrap(try release.download(after: "1.9.9", arm: true))
        XCTAssertEqual(url.absoluteString, "https://github.com/LeoonLiang/BlueMate/releases/download/v1.10.0/BlueMate-Apple-Silicon.zip")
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
