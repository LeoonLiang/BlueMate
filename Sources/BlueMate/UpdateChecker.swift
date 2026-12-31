import AppKit
import Combine
import Foundation

enum UpdateError: LocalizedError {
    case invalidTag(String)
    case missingAsset(String)
    case badResponse
    case http(Int)
    case unexpectedArchive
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

        enum CodingKeys: String, CodingKey {
            case name, browserDownloadURL = "browser_download_url"
        }
    }

    let tagName: String
    let assets: [Asset]
    let draft: Bool
    let prerelease: Bool

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name", assets, draft, prerelease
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

    /// 返回当前芯片对应的安装包地址；不比 `current` 新时返回 nil；标签非法或缺少安装包时抛错。
    func download(after current: String, arm: Bool) throws -> URL? {
        guard !draft, !prerelease else { return nil }
        let latest = try Self.versionComponents(tagName)
        let installed = try Self.versionComponents(current)
        guard Self.isNewer(latest, than: installed) else { return nil }
        let name = arm ? GitHubUpdate.appleSiliconAsset : GitHubUpdate.intelAsset
        guard let asset = assets.first(where: { $0.name == name }) else {
            throw UpdateError.missingAsset(name)
        }
        if let url = asset.browserDownloadURL { return url }
        return URL(string: "https://github.com/\(GitHubUpdate.repository)/releases/download/\(tagName)/\(name)")
    }
}

enum GitHubUpdate {
    static let repository = "LeoonLiang/BlueMate"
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

    static func download(_ url: URL, progress: @escaping @Sendable (Double?) -> Void) async throws -> URL {
        var request = URLRequest(url: url)
        request.setValue("BlueMate", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 120
        let (bytes, response) = try await URLSession.shared.bytes(for: request)
        guard let http = response as? HTTPURLResponse else { throw UpdateError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw UpdateError.http(http.statusCode) }
        let expected = http.expectedContentLength

        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("BlueMate-update-\(UUID().uuidString).zip")
        FileManager.default.createFile(atPath: destination.path, contents: nil)
        let handle = try FileHandle(forWritingTo: destination)
        defer { try? handle.close() }

        var buffer = Data()
        buffer.reserveCapacity(1 << 16)
        var received: Int64 = 0
        for try await byte in bytes {
            buffer.append(byte)
            if buffer.count >= 1 << 16 {
                try handle.write(contentsOf: buffer)
                received += Int64(buffer.count)
                buffer.removeAll(keepingCapacity: true)
                progress(expected > 0 ? min(1, Double(received) / Double(expected)) : nil)
            }
        }
        if !buffer.isEmpty {
            try handle.write(contentsOf: buffer)
            received += Int64(buffer.count)
        }
        progress(expected > 0 ? 1 : nil)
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
        guard let plist = NSDictionary(contentsOf: plistURL),
              let version = plist["CFBundleShortVersionString"] as? String
        else { throw UpdateError.unexpectedArchive }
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

@MainActor
final class UpdateController: ObservableObject {
    enum State: Equatable {
        case idle
        case checking
        case upToDate
        case available(version: String, url: URL)
        case downloading(progress: Double?)
        case installing
        case failed(String)
    }

    @Published private(set) var state: State = .idle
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
                if let url = try release.download(after: currentVersion, arm: GitHubUpdate.isAppleSilicon) {
                    state = .available(version: release.tagName, url: url)
                } else {
                    state = .upToDate
                }
            } catch {
                state = .failed(error.localizedDescription)
            }
        }
    }

    func install() {
        guard case .available(let version, let url) = state else { return }
        state = .downloading(progress: nil)
        Task {
            do {
                let zip = try await GitHubUpdate.download(url) { [weak self] progress in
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
