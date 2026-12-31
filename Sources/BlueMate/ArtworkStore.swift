import Combine
import CryptoKit
import Foundation

struct ArtProduct: Codable, Hashable, Identifiable {
    let id: String
    let title: String
    let keywords: [String]
    let animated: Bool
    let file: String
    let sha256: String
    let size: Int?
    let columns: Int?
    let frameSize: Int?
    let frames: Int?

    var columnsCount: Int { columns ?? 8 }
    var cellSize: Int { frameSize ?? 360 }
    var frameCount: Int { animated ? (frames ?? 61) : 1 }
}

struct ArtCatalog: Decodable {
    let version: Int
    let products: [ArtProduct]

    func validated() throws -> ArtCatalog {
        var ids = Set<String>()
        for product in products {
            guard !product.id.isEmpty, ids.insert(product.id).inserted,
                  !product.title.isEmpty, !product.keywords.isEmpty,
                  Self.isSafeFileName(product.file),
                  product.sha256.count == 64, product.sha256.allSatisfy(\.isHexDigit)
            else { throw ArtworkError.invalidManifest }
        }
        return self
    }

    static func isSafeFileName(_ name: String) -> Bool {
        !name.isEmpty && !name.contains("/") && !name.contains("\\") && !name.contains("..")
    }
}

enum ArtworkError: LocalizedError {
    case invalidManifest
    case badResponse
    case http(Int)
    case digestMismatch
    case deleteFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidManifest: return L10n.tr("素材清单无效")
        case .badResponse: return L10n.tr("素材服务器返回了无法识别的数据")
        case .http(let status): return L10n.trf("下载失败（HTTP %d）", status)
        case .digestMismatch: return L10n.tr("素材校验失败：文件与远端清单不一致")
        case .deleteFailed(let reason): return L10n.trf("删除失败：%@", reason)
        }
    }
}

@MainActor
final class ArtworkStore: ObservableObject {
    nonisolated static let catalogURL = URL(string: "https://leoonliang.github.io/BlueMate/artworks/manifest.json")!

    nonisolated static var defaultLocalDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("BlueMate/Artworks", isDirectory: true)
    }

    nonisolated static var defaultBundledDirectory: URL? {
        let fm = FileManager.default
        if let packaged = Bundle.main.resourceURL?.appendingPathComponent("Artworks"),
           fm.fileExists(atPath: packaged.appendingPathComponent("manifest.json").path) {
            return packaged
        }
        let repo = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Resources/Artworks")
        return fm.fileExists(atPath: repo.appendingPathComponent("manifest.json").path) ? repo : nil
    }

    @Published private(set) var products: [ArtProduct]
    @Published private(set) var remoteProducts: [ArtProduct]?
    @Published private(set) var installedIDs: Set<String> = []
    @Published private(set) var outdatedIDs: Set<String> = []
    @Published private(set) var downloadingIDs: Set<String> = []
    @Published private(set) var loadingCatalog = false
    @Published var catalogError: String?
    @Published var actionError: String?

    private let bundledDirectory: URL?
    private let localDirectory: URL
    private let catalogURL: URL
    private let defaults: UserDefaults
    private let bundledProducts: [ArtProduct]
    private let session: URLSession
    private var preloadedIDs: Set<String> = []

    init(bundledDirectory: URL? = ArtworkStore.defaultBundledDirectory,
         localDirectory: URL = ArtworkStore.defaultLocalDirectory,
         catalogURL: URL = ArtworkStore.catalogURL,
         defaults: UserDefaults = .standard,
         session: URLSession = .shared) {
        self.bundledDirectory = bundledDirectory
        self.localDirectory = localDirectory
        self.catalogURL = catalogURL
        self.defaults = defaults
        self.session = session
        let bundled = Self.loadCatalog(bundledDirectory?.appendingPathComponent("manifest.json")) ?? []
        let cached = Self.loadCatalog(localDirectory.appendingPathComponent("catalog.json"))
        bundledProducts = bundled
        remoteProducts = cached
        products = Self.merge(remote: cached, bundled: bundled)
        refreshInstalled()
    }

    var displayProducts: [ArtProduct] { remoteProducts ?? products }

    var installedProducts: [ArtProduct] { products.filter { installedIDs.contains($0.id) } }

    func product(id: String) -> ArtProduct? { products.first { $0.id == id } }

    func fileURL(for product: ArtProduct) -> URL? {
        guard ArtCatalog.isSafeFileName(product.file) else { return nil }
        let local = localDirectory.appendingPathComponent(product.file)
        if FileManager.default.fileExists(atPath: local.path) { return local }
        guard !isDeleted(product.id), let bundledDirectory else { return nil }
        let bundled = bundledDirectory.appendingPathComponent(product.file)
        return FileManager.default.fileExists(atPath: bundled.path) ? bundled : nil
    }

    func match(_ name: String) -> ArtProduct? {
        let key = Self.normalize(name)
        guard !key.isEmpty else { return nil }
        var candidates: [(keyword: String, order: Int, product: ArtProduct)] = []
        for (index, product) in products.enumerated() {
            for keyword in product.keywords {
                let normalized = Self.normalize(keyword)
                if !normalized.isEmpty { candidates.append((normalized, index, product)) }
            }
        }
        candidates.sort { a, b in
            if a.keyword.count != b.keyword.count { return a.keyword.count > b.keyword.count }
            return a.order < b.order
        }
        guard let best = candidates.first(where: { key.contains($0.keyword) }),
              installedIDs.contains(best.product.id)
        else { return nil }
        return best.product
    }

    func overrideID(for device: BTDevice) -> String? {
        guard let id = defaults.string(forKey: artworkKey(device)), installedIDs.contains(id) else { return nil }
        return id
    }

    func setOverride(_ id: String?, for device: BTDevice) {
        if let id {
            defaults.set(id, forKey: artworkKey(device))
        } else {
            defaults.removeObject(forKey: artworkKey(device))
        }
    }

    func artwork(for device: BTDevice) -> ArtProduct? {
        if let id = overrideID(for: device), let product = product(id: id) { return product }
        return match(device.name)
    }

    func preloadArtwork(for devices: [BTDevice]) {
        for device in devices {
            guard let product = artwork(for: device), !preloadedIDs.contains(product.id),
                  let url = fileURL(for: product) else { continue }
            preloadedIDs.insert(product.id)
            ArtworkFrames.preload(for: product, at: url)
        }
    }

    func refreshCatalog() async {
        guard !loadingCatalog else { return }
        loadingCatalog = true
        catalogError = nil
        defer { loadingCatalog = false }
        do {
            var request = URLRequest(url: catalogURL)
            request.setValue("BlueMate", forHTTPHeaderField: "User-Agent")
            request.timeoutInterval = 15
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else { throw ArtworkError.badResponse }
            guard (200..<300).contains(http.statusCode) else { throw ArtworkError.http(http.statusCode) }
            guard let catalog = try? JSONDecoder().decode(ArtCatalog.self, from: data),
                  let valid = try? catalog.validated()
            else { throw ArtworkError.invalidManifest }
            remoteProducts = valid.products
            products = Self.merge(remote: valid.products, bundled: bundledProducts)
            try? writeCache(data)
            refreshInstalled()
        } catch {
            catalogError = error.localizedDescription
        }
    }

    func download(_ product: ArtProduct) async {
        guard !downloadingIDs.contains(product.id) else { return }
        downloadingIDs.insert(product.id)
        actionError = nil
        defer { downloadingIDs.remove(product.id) }
        do {
            let data = try await fetch(product)
            try FileManager.default.createDirectory(at: localDirectory, withIntermediateDirectories: true)
            try data.write(to: localDirectory.appendingPathComponent(product.file), options: .atomic)
            defaults.removeObject(forKey: deletedKey(product.id))
            refreshInstalled()
            if let url = fileURL(for: product) {
                preloadedIDs.insert(product.id)
                ArtworkFrames.preload(for: product, at: url)
            }
        } catch {
            actionError = error.localizedDescription
        }
    }

    func delete(_ product: ArtProduct) {
        actionError = nil
        let fm = FileManager.default
        let local = localDirectory.appendingPathComponent(product.file)
        preloadedIDs.remove(product.id)
        do {
            if fm.fileExists(atPath: local.path) { try fm.removeItem(at: local) }
        } catch {
            actionError = ArtworkError.deleteFailed(error.localizedDescription).errorDescription
            return
        }
        if let bundledDirectory {
            let bundled = bundledDirectory.appendingPathComponent(product.file)
            if fm.fileExists(atPath: bundled.path) {
                defaults.set(true, forKey: deletedKey(product.id))
            }
        }
        refreshInstalled()
    }

    private func fetch(_ product: ArtProduct) async throws -> Data {
        guard ArtCatalog.isSafeFileName(product.file),
              let url = URL(string: product.file, relativeTo: catalogURL)?.absoluteURL
        else { throw ArtworkError.badResponse }
        var request = URLRequest(url: url)
        request.setValue("BlueMate", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 30
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ArtworkError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw ArtworkError.http(http.statusCode) }
        let digest = SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        guard digest == product.sha256.lowercased() else { throw ArtworkError.digestMismatch }
        return data
    }

    private func writeCache(_ data: Data) throws {
        try FileManager.default.createDirectory(at: localDirectory, withIntermediateDirectories: true)
        try data.write(to: localDirectory.appendingPathComponent("catalog.json"), options: .atomic)
    }

    private func refreshInstalled() {
        var installed = Set<String>()
        var outdated = Set<String>()
        for product in products {
            guard let url = fileURL(for: product) else { continue }
            installed.insert(product.id)
            if let actual = try? GitHubUpdate.sha256Hex(of: url), actual != product.sha256.lowercased() {
                outdated.insert(product.id)
            }
        }
        installedIDs = installed
        outdatedIDs = outdated
    }

    private func artworkKey(_ device: BTDevice) -> String { "headphoneArt." + device.address }

    private func deletedKey(_ id: String) -> String { "artDeleted." + id }

    private func isDeleted(_ id: String) -> Bool { defaults.bool(forKey: deletedKey(id)) }

    private static func loadCatalog(_ url: URL?) -> [ArtProduct]? {
        guard let url, let data = try? Data(contentsOf: url),
              let catalog = try? JSONDecoder().decode(ArtCatalog.self, from: data),
              let valid = try? catalog.validated()
        else { return nil }
        return valid.products
    }

    private static func merge(remote: [ArtProduct]?, bundled: [ArtProduct]) -> [ArtProduct] {
        guard let remote else { return bundled }
        let known = Set(remote.map(\.id))
        return remote + bundled.filter { !known.contains($0.id) }
    }

    private static func normalize(_ name: String) -> String {
        name.lowercased().filter { $0.isLetter || $0.isNumber }
    }
}
