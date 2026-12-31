import XCTest
@testable import BlueMate

private final class StubURLProtocol: URLProtocol {
    static var handler: ((URLRequest) -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.handler, let url = request.url else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        let (status, data) = handler(request)
        let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: "HTTP/1.1",
                                       headerFields: ["Content-Type": "application/octet-stream"])!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class ArtTests: XCTestCase {
    private func temporaryDirectory() -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("bluemate-art-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func temporaryDefaults() -> (defaults: UserDefaults, suite: String) {
        let suite = "bluemate-art-\(UUID().uuidString)"
        return (UserDefaults(suiteName: suite)!, suite)
    }

    private var repoRoot: URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
    }

    @MainActor func testProductSelection() throws {
        let (defaults, suite) = temporaryDefaults()
        let directory = temporaryDirectory()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        let store = ArtworkStore(localDirectory: directory, defaults: defaults)
        XCTAssertEqual(store.match("我的 AirPods Pro 2")?.id, "airpods-pro")
        XCTAssertEqual(store.match("AIRPODS MAX")?.id, "airpods-max-midnight")
        XCTAssertEqual(store.match("我的Airpods")?.id, "airpods-mid")
        XCTAssertNil(store.match("Keyboard"))
    }

    @MainActor func testManualSelectionIsPerDevice() throws {
        let (defaults, suite) = temporaryDefaults()
        let directory = temporaryDirectory()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        let store = ArtworkStore(localDirectory: directory, defaults: defaults)
        let device = BTDevice(address: "A", name: "AirPods", connected: true, minorType: "Headphones", services: [])
        let other = BTDevice(address: "B", name: device.name, connected: true, minorType: "Headphones", services: [])
        store.setOverride("airpods-pro", for: device)
        XCTAssertEqual(store.artwork(for: device)?.id, "airpods-pro")
        XCTAssertEqual(store.artwork(for: other)?.id, "airpods-mid")
        store.setOverride(nil, for: device)
        XCTAssertEqual(store.artwork(for: device)?.id, "airpods-mid")
    }

    @MainActor func testDeletingBundledArtworkHidesItUntilFileReturns() throws {
        let (defaults, suite) = temporaryDefaults()
        let directory = temporaryDirectory()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        let store = ArtworkStore(localDirectory: directory, defaults: defaults)
        let product = try XCTUnwrap(store.product(id: "airpods-pro"))
        XCTAssertTrue(store.installedIDs.contains(product.id))

        store.delete(product)
        XCTAssertFalse(store.installedIDs.contains(product.id))
        XCTAssertNil(store.fileURL(for: product))
        XCTAssertNil(store.match("AirPods Pro"))

        let reloaded = ArtworkStore(localDirectory: directory, defaults: defaults)
        XCTAssertFalse(reloaded.installedIDs.contains(product.id))

        let bundled = try XCTUnwrap(ArtworkStore.defaultBundledDirectory?.appendingPathComponent(product.file))
        try FileManager.default.copyItem(at: bundled, to: directory.appendingPathComponent(product.file))
        let restored = ArtworkStore(localDirectory: directory, defaults: defaults)
        XCTAssertTrue(restored.installedIDs.contains(product.id))
        XCTAssertEqual(restored.match("AirPods Pro")?.id, "airpods-pro")
    }

    @MainActor func testCachedRemoteCatalogAndOutdatedLocalFile() throws {
        let siteDirectory = repoRoot.appendingPathComponent("site/artworks")
        let directory = temporaryDirectory()
        let (defaults, suite) = temporaryDefaults()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        try FileManager.default.copyItem(at: siteDirectory.appendingPathComponent("manifest.json"),
                                         to: directory.appendingPathComponent("catalog.json"))
        try FileManager.default.copyItem(at: siteDirectory.appendingPathComponent("studio.png"),
                                         to: directory.appendingPathComponent("clip.webp"))

        let store = ArtworkStore(localDirectory: directory, defaults: defaults)
        XCTAssertEqual(store.displayProducts.count, 14)
        XCTAssertTrue(store.installedIDs.contains("clip"))
        XCTAssertTrue(store.outdatedIDs.contains("clip"))

        let clip = try XCTUnwrap(store.product(id: "clip"))
        store.delete(clip)
        XCTAssertFalse(store.installedIDs.contains("clip"))
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent("clip.webp").path))
    }

    @MainActor func testAllSiteArtworksDecode() throws {
        let siteDirectory = repoRoot.appendingPathComponent("site/artworks")
        let directory = temporaryDirectory()
        let (defaults, suite) = temporaryDefaults()
        defer {
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        for name in try FileManager.default.contentsOfDirectory(atPath: siteDirectory.path) {
            let target = name == "manifest.json" ? "catalog.json" : name
            try FileManager.default.copyItem(at: siteDirectory.appendingPathComponent(name),
                                             to: directory.appendingPathComponent(target))
        }

        let store = ArtworkStore(localDirectory: directory, defaults: defaults)
        XCTAssertEqual(store.installedProducts.count, 14)
        XCTAssertTrue(store.outdatedIDs.isEmpty)
        for product in store.installedProducts {
            let url = try XCTUnwrap(store.fileURL(for: product))
            let frames = ArtworkFrames.frames(for: product, at: url)
            XCTAssertEqual(frames.count, product.animated ? 61 : 1, product.id)
            if product.animated {
                XCTAssertTrue(frames.allSatisfy { $0.width == 360 && $0.height == 360 }, product.id)
            } else {
                XCTAssertTrue(frames.allSatisfy { $0.width > 100 && $0.height > 100 }, product.id)
            }
        }
    }

    @MainActor func testRefreshCatalogAndDownloadWithStubNetwork() async throws {
        let siteDirectory = repoRoot.appendingPathComponent("site/artworks")
        let manifestData = try Data(contentsOf: siteDirectory.appendingPathComponent("manifest.json"))
        let clipData = try Data(contentsOf: siteDirectory.appendingPathComponent("clip.webp"))
        let directory = temporaryDirectory()
        let (defaults, suite) = temporaryDefaults()
        defer {
            StubURLProtocol.handler = nil
            defaults.removePersistentDomain(forName: suite)
            try? FileManager.default.removeItem(at: directory)
        }
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let base = URL(string: "https://example.test/artworks/manifest.json")!
        StubURLProtocol.handler = { request in
            switch request.url?.lastPathComponent ?? "" {
            case "manifest.json": return (200, manifestData)
            case "clip.webp": return (200, clipData)
            default: return (404, Data())
            }
        }
        let store = ArtworkStore(localDirectory: directory, catalogURL: base, defaults: defaults, session: session)
        await store.refreshCatalog()
        XCTAssertNil(store.catalogError)
        XCTAssertEqual(store.displayProducts.count, 14)
        XCTAssertTrue(FileManager.default.fileExists(atPath: directory.appendingPathComponent("catalog.json").path))

        let clip = try XCTUnwrap(store.product(id: "clip"))
        XCTAssertFalse(store.installedIDs.contains("clip"))
        await store.download(clip)
        XCTAssertNil(store.actionError)
        XCTAssertTrue(store.installedIDs.contains("clip"))
        XCTAssertFalse(store.outdatedIDs.contains("clip"))
        XCTAssertEqual(store.match("HUAWEI FreeClip")?.id, "clip")
        XCTAssertEqual(try Data(contentsOf: directory.appendingPathComponent("clip.webp")), clipData)

        let bad = ArtProduct(id: "bad", title: "Bad", keywords: ["bad"], animated: false, file: "clip.webp",
                             sha256: String(repeating: "0", count: 64), size: nil, columns: nil, frameSize: nil, frames: nil)
        await store.download(bad)
        XCTAssertNotNil(store.actionError)

        let missing = ArtProduct(id: "missing", title: "Missing", keywords: ["missing"], animated: false,
                                 file: "missing.webp", sha256: String(repeating: "a", count: 64),
                                 size: nil, columns: nil, frameSize: nil, frames: nil)
        await store.download(missing)
        XCTAssertNotNil(store.actionError)

        StubURLProtocol.handler = { _ in (500, Data()) }
        let cached = ArtworkStore(localDirectory: directory, catalogURL: base, defaults: defaults, session: session)
        await cached.refreshCatalog()
        XCTAssertNotNil(cached.catalogError)
        XCTAssertEqual(cached.displayProducts.count, 14)
    }

    func testManifestsAndFilesAreConsistent() throws {
        let site = try JSONDecoder().decode(
            ArtCatalog.self, from: Data(contentsOf: repoRoot.appendingPathComponent("site/artworks/manifest.json"))
        ).validated()
        let bundled = try JSONDecoder().decode(
            ArtCatalog.self, from: Data(contentsOf: repoRoot.appendingPathComponent("Resources/Artworks/manifest.json"))
        ).validated()
        XCTAssertEqual(bundled.products.map(\.id), ["airpods-pro", "airpods-mid", "airpods-max-midnight"])

        let siteByID = Dictionary(uniqueKeysWithValues: site.products.map { ($0.id, $0) })
        for product in site.products {
            let url = repoRoot.appendingPathComponent("site/artworks").appendingPathComponent(product.file)
            XCTAssertEqual(try GitHubUpdate.sha256Hex(of: url), product.sha256, product.id)
            XCTAssertEqual(try XCTUnwrap(product.size), try FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int)
        }
        for product in bundled.products {
            let url = repoRoot.appendingPathComponent("Resources/Artworks").appendingPathComponent(product.file)
            XCTAssertEqual(try GitHubUpdate.sha256Hex(of: url), product.sha256, product.id)
            XCTAssertEqual(siteByID[product.id]?.sha256, product.sha256, product.id)
        }
    }
}
