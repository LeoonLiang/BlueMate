import AppKit
import Combine
import CryptoKit
import Foundation

enum UpdateError: LocalizedError {
    case invalidTag(String)
    case missingAsset(String)
    case badResponse
    case http(Int)
    case unexpectedArchive
    case notBlueMate
    case digestMismatch
    case versionMismatch(expected: String, actual: String)
    case notRunningFromApp
    case installFailed(String)

    var errorDescription: String? {
        switch self {
        case .invalidTag(let tag): return L10n.trf("更新标签格式无效：%@", tag)
        case .missingAsset(let name): return L10n.trf("该版本没有适用于当前芯片的安装包（%@）", name)
        case .badResponse: return L10n.tr("GitHub 返回了无法识别的数据")
        case .http(let status): return L10n.trf("下载失败（HTTP %d）", status)
        case .unexpectedArchive: return L10n.tr("更新包内容不完整")
        case .notBlueMate: return L10n.tr("更新包不是 BlueMate 应用")
        case .digestMismatch: return L10n.tr("更新包校验失败：内容与发布记录不一致")
        case .versionMismatch(let expected, let actual): return L10n.trf("更新包版本不符：期望 %@，实际 %@", expected, actual)
        case .notRunningFromApp: return L10n.tr("请先把 BlueMate 放进「应用程序」文件夹再更新")
        case .installFailed(let reason): return L10n.trf("替换应用失败：%@", reason)
        }
    }
}

struct GitHubRelease: Decodable {
    struct Asset: Decodable {
        let name: String
        let browserDownloadURL: URL?
        let digest: String?

        enum CodingKeys: String, CodingKey {
            case name, digest, browserDownloadURL = "browser_download_url"
        }
    }

    struct Artifact: Equatable {
        let url: URL
        let digest: String?
    }

    let tagName: String
    let assets: [Asset]
    let draft: Bool
    let prerelease: Bool
    let body: String?

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name", assets, draft, prerelease, body
    }
}

extension GitHubRelease {
    static func versionComponents(_ raw: String) throws -> [Int] {
        var tag = raw
        if tag.hasPrefix("v") { tag.removeFirst() }
        let parts = tag.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.allSatisfy({ part in
            !part.isEmpty && part.allSatisfy { $0.isASCII && $0.isNumber }
        }) else { throw UpdateError.invalidTag(raw) }
        return parts.compactMap { Int($0) }
    }

    private static func isNewer(_ lhs: [Int], than rhs: [Int]) -> Bool {
        for (a, b) in zip(lhs, rhs) where a != b { return a > b }
        return false
    }

    /// 返回当前芯片对应的安装包信息；不比 `current` 新时返回 nil；标签非法或缺少安装包时抛错。
    func download(after current: String, arm: Bool) throws -> Artifact? {
        guard !draft, !prerelease else { return nil }
        let latest = try Self.versionComponents(tagName)
        let installed = try Self.versionComponents(current)
        guard Self.isNewer(latest, than: installed) else { return nil }
        let name = arm ? GitHubUpdate.appleSiliconAsset : GitHubUpdate.intelAsset
        guard let asset = assets.first(where: { $0.name == name }) else {
            throw UpdateError.missingAsset(name)
        }
        let url = asset.browserDownloadURL
            ?? URL(string: "https://github.com/\(GitHubUpdate.repository)/releases/download/\(tagName)/\(name)")!
        return Artifact(url: url, digest: asset.digest)
    }
}

enum GitHubUpdate {
    static let repository = "LeoonLiang/BlueMate"
    static let bundleIdentifier = "local.leoon.BlueMate"
    static let appleSiliconAsset = "BlueMate-Apple-Silicon.zip"
    static let intelAsset = "BlueMate-Intel.zip"

    static var isAppleSilicon: Bool {
        #if arch(arm64)
        return true
        #else
        return false
        #endif
    }

    private static var info: [String: Any] {
        if let bundle = Bundle.main.infoDictionary, bundle["CFBundleIdentifier"] as? String == "local.leoon.BlueMate" {
            return bundle
        }
        // swift test 的宿主是 xctest，Bundle.main 不是 BlueMate.app；开发态回退读仓库里的 Info.plist
        let dev = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/Info.plist")
        return (NSDictionary(contentsOf: dev) as? [String: Any]) ?? Bundle.main.infoDictionary ?? [:]
    }

    static var currentVersion: String {
        info["CFBundleShortVersionString"] as? String ?? "0.0.0"
    }

    static var currentBuild: String {
        info["CFBundleVersion"] as? String ?? "0"
    }

    static func latestRelease() async throws -> GitHubRelease {
        guard let url = URL(string: "https://api.github.com/repos/\(repository)/releases/latest") else {
            throw UpdateError.badResponse
        }
        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("BlueMate", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw UpdateError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw UpdateError.http(http.statusCode) }
        return try JSONDecoder().decode(GitHubRelease.self, from: data)
    }

    /// GitHub Release API 的资产摘要形如 `sha256:<hex>`；仅识别 SHA-256。
    static func expectedSHA256(from digest: String?) -> String? {
        guard let digest else { return nil }
        let trimmed = digest.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard trimmed.hasPrefix("sha256:") else { return nil }
        let hex = String(trimmed.dropFirst("sha256:".count))
        guard hex.count == 64, hex.allSatisfy(\.isHexDigit) else { return nil }
        return hex
    }

    static func sha256Hex(of url: URL) throws -> String {
        var hasher = SHA256()
        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hasher.update(data: chunk)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    static func download(_ url: URL, digest: String?, progress: @escaping @Sendable (Double?) -> Void) async throws -> URL {
        var request = URLRequest(url: url)
        request.setValue("BlueMate", forHTTPHeaderField: "User-Agent")
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("BlueMate-update-\(UUID().uuidString).zip")
        let downloader = UpdateDownloadDelegate(destination: destination, onProgress: progress)
        _ = try await downloader.start(request)
        if let expected = expectedSHA256(from: digest) {
            let actual = try sha256Hex(of: destination)
            guard actual == expected else {
                try? FileManager.default.removeItem(at: destination)
                throw UpdateError.digestMismatch
            }
        }
        progress(1)
        return destination
    }

    /// 解压、校验版本、原子替换当前 .app，返回替换后的应用路径。
    static func install(zip: URL, expectedVersion: String) throws -> URL {
        let fm = FileManager.default
        let appURL = Bundle.main.bundleURL
        guard appURL.pathExtension == "app" else { throw UpdateError.notRunningFromApp }
        let wanted = expectedVersion.hasPrefix("v") ? String(expectedVersion.dropFirst()) : expectedVersion

        let staging = fm.temporaryDirectory.appendingPathComponent("BlueMate-staging-\(UUID().uuidString)")
        try fm.createDirectory(at: staging, withIntermediateDirectories: true)
        defer {
            try? fm.removeItem(at: staging)
            try? fm.removeItem(at: zip)
        }

        let unzip = try Shell.runSync("/usr/bin/ditto", ["-x", "-k", zip.path, staging.path], timeout: 120)
        guard unzip.ok else {
            throw UpdateError.installFailed(unzip.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        let extracted = staging.appendingPathComponent("BlueMate.app")
        let plistURL = extracted.appendingPathComponent("Contents/Info.plist")
        guard let plist = NSDictionary(contentsOf: plistURL) else { throw UpdateError.unexpectedArchive }
        guard plist["CFBundleIdentifier"] as? String == GitHubUpdate.bundleIdentifier else {
            throw UpdateError.notBlueMate
        }
        guard let version = plist["CFBundleShortVersionString"] as? String else {
            throw UpdateError.unexpectedArchive
        }
        guard version == wanted else {
            throw UpdateError.versionMismatch(expected: wanted, actual: version)
        }

        let sibling = appURL.deletingLastPathComponent()
            .appendingPathComponent("BlueMate.app.updating-\(UUID().uuidString)")
        let copy = try Shell.runSync("/usr/bin/ditto", [extracted.path, sibling.path], timeout: 120)
        guard copy.ok else {
            try? fm.removeItem(at: sibling)
            throw UpdateError.installFailed(copy.stderr.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        do {
            _ = try fm.replaceItemAt(appURL, withItemAt: sibling)
        } catch {
            try? fm.removeItem(at: sibling)
            throw UpdateError.installFailed(error.localizedDescription)
        }
        return appURL
    }

    @MainActor
    static func relaunch(at appURL: URL) async throws {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            NSWorkspace.shared.openApplication(at: appURL, configuration: configuration) { _, error in
                if let error {
                    continuation.resume(throwing: error)
                } else {
                    continuation.resume()
                }
            }
        }
        NSApp.terminate(nil)
    }
}

/// 用 URLSessionDownloadTask 直接写盘并按字节进度回调，替代逐字节 AsyncBytes 循环。
private final class UpdateDownloadDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let destination: URL
    private let onProgress: @Sendable (Double?) -> Void
    private let lock = NSLock()
    private var continuation: CheckedContinuation<URL, Error>?
    private var session: URLSession?

    init(destination: URL, onProgress: @escaping @Sendable (Double?) -> Void) {
        self.destination = destination
        self.onProgress = onProgress
    }

    func start(_ request: URLRequest) async throws -> URL {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 300
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
        let task = session.downloadTask(with: request)
        return try await withCheckedThrowingContinuation { continuation in
            lock.lock()
            self.continuation = continuation
            self.session = session
            lock.unlock()
            task.resume()
        }
    }

    private func finish(_ result: Result<URL, Error>) {
        lock.lock()
        let continuation = self.continuation
        self.continuation = nil
        let session = self.session
        self.session = nil
        lock.unlock()
        guard let continuation else { return }
        session?.finishTasksAndInvalidate()
        continuation.resume(with: result)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard totalBytesExpectedToWrite > 0 else {
            onProgress(nil)
            return
        }
        onProgress(min(1, Double(totalBytesWritten) / Double(totalBytesExpectedToWrite)))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let http = downloadTask.response as? HTTPURLResponse else {
            finish(.failure(UpdateError.badResponse))
            return
        }
        guard (200..<300).contains(http.statusCode) else {
            finish(.failure(UpdateError.http(http.statusCode)))
            return
        }
        do {
            let fm = FileManager.default
            try? fm.removeItem(at: destination)
            try fm.moveItem(at: location, to: destination)
            finish(.success(destination))
        } catch {
            finish(.failure(error))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error { finish(.failure(error)) }
    }
}

@MainActor
final class UpdateController: ObservableObject {
    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(version: String, url: URL, digest: String?)
        case downloading(progress: Double?)
        case installing
        case failed(String)
    }

    @Published private(set) var state: State = .idle
    @Published private(set) var releaseNotes: String?
    @Published private(set) var latestTag: String?
    let currentVersion = GitHubUpdate.currentVersion
    let currentBuild = GitHubUpdate.currentBuild

    var isBusy: Bool {
        switch state {
        case .checking, .downloading, .installing: return true
        default: return false
        }
    }

    func check() {
        guard !isBusy else { return }
        state = .checking
        Task {
            do {
                let release = try await GitHubUpdate.latestRelease()
                latestTag = release.tagName
                releaseNotes = release.body
                if let artifact = try release.download(after: currentVersion, arm: GitHubUpdate.isAppleSilicon) {
                    state = .available(version: release.tagName, url: artifact.url, digest: artifact.digest)
                } else {
                    state = .upToDate
                }
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    func install() {
        guard case .available(let version, let url, let digest) = state else { return }
        state = .downloading(progress: nil)
        Task {
            do {
                let zip = try await GitHubUpdate.download(url, digest: digest) { [weak self] progress in
                    Task { @MainActor in
                        guard let self, case .downloading = self.state else { return }
                        self.state = .downloading(progress: progress)
                    }
                }
                state = .installing
                let appURL = try await Task.detached(priority: .userInitiated) {
                    try GitHubUpdate.install(zip: zip, expectedVersion: version)
                }.value
                do {
                    try await GitHubUpdate.relaunch(at: appURL)
                } catch {
                    state = .failed(L10n.tr("更新已安装，请手动重新打开 BlueMate"))
                }
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }
}
