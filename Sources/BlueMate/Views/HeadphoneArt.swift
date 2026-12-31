import SwiftUI
import ImageIO

enum Headphone: String, CaseIterable {
    case pro = "airpods-pro", pods = "airpods-mid", max = "airpods-max-midnight"
    case clip, clip2, freebudspro5, studio, power

    var title: String {
        switch self {
        case .pods: return "AirPods"
        case .pro: return "AirPods Pro"
        case .max: return "AirPods Max"
        case .clip: return "HUAWEI FreeClip"
        case .clip2: return "HUAWEI FreeClip 2"
        case .freebudspro5: return "FreeBuds Pro 5"
        case .studio: return "Beats Studio Pro"
        case .power: return "Powerbeats Pro 2"
        }
    }

    static func match(_ name: String) -> Self? {
        let key = name.lowercased().filter { $0.isLetter || $0.isNumber }
        let candidates: [(String, Self)] = [
            ("airpodsmax", .max), ("airpodspro", .pro), ("airpods", .pods),
            ("freeclip2", .clip2), ("freeclip", .clip),
            ("freebudspro5", .freebudspro5), ("beatsstudiopro", .studio), ("powerbeatspro2", .power)
        ]
        return candidates.first { key.contains($0.0) }?.1
    }

    var animated: Bool { self == .pro || self == .pods || self == .max || self == .clip }

    static var directory: URL {
        let packaged = Bundle.main.resourceURL?.appendingPathComponent("Headphones")
        if let packaged, FileManager.default.fileExists(atPath: packaged.path) { return packaged }
        return URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources/Headphones")
    }

    func file(_ part: String = "") -> URL {
        Self.directory.appendingPathComponent(rawValue + part + ".png")
    }

    func frames() -> [CGImage] {
        FrameCache.shared.frames(for: self) { loadFrames() }
    }

    private func loadFrames() -> [CGImage] {
        let paths = animated ? (0...60).map { String(format: "/%02d", $0) } : [""]
        var images = [CGImage]()
        for path in paths {
            guard !Task.isCancelled,
                  let source = CGImageSourceCreateWithURL(file(path) as CFURL, nil),
                  let image = CGImageSourceCreateImageAtIndex(source, 0, [kCGImageSourceShouldCacheImmediately: true] as CFDictionary)
            else { return [] }
            images.append(image)
        }
        return images
    }
}

/// 解码后的帧序列最近最少使用缓存，避免每次连接弹窗都重新解码 61 张 PNG。
private final class FrameCache: @unchecked Sendable {
    static let shared = FrameCache()
    private let lock = NSLock()
    private var storage: [Headphone: [CGImage]] = [:]
    private var usage: [Headphone] = []
    private let capacity = 2

    func frames(for product: Headphone, load: () -> [CGImage]) -> [CGImage] {
        lock.lock()
        if let cached = storage[product] {
            touch(product)
            lock.unlock()
            return cached
        }
        lock.unlock()
        let loaded = load()
        guard !loaded.isEmpty else { return [] }
        lock.lock()
        storage[product] = loaded
        touch(product)
        while usage.count > capacity, let evicted = usage.first {
            usage.removeFirst()
            storage[evicted] = nil
        }
        lock.unlock()
        return loaded
    }

    private func touch(_ product: Headphone) {
        usage.removeAll { $0 == product }
        usage.append(product)
    }
}

// A single Core Animation transaction plays the pre-rendered sequence.
// The final frame stays in the model layer when the animation is released.
private struct ProductSequence: NSViewRepresentable {
    let frames: [CGImage]
    let reduceMotion: Bool

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        view.wantsLayer = true
        view.layer?.contentsGravity = .resizeAspect
        view.layer?.contents = frames.last
        if !reduceMotion, frames.count > 1 {
            let motion = CAKeyframeAnimation(keyPath: "contents")
            motion.calculationMode = .discrete
            motion.values = frames
            motion.duration = 1.14
            motion.beginTime = CACurrentMediaTime() + 0.09
            motion.fillMode = .backwards
            view.layer?.add(motion, forKey: "opening")
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        if reduceMotion { view.layer?.removeAnimation(forKey: "opening") }
    }
}

struct HeadphoneArt: View {
    let product: Headphone
    let compact: Bool
    let symbol: String
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var frames: [CGImage] = []
    @State private var raised = false
    @State private var missing = false

    var body: some View {
        ZStack {
            if missing {
                Image(systemName: symbol).resizable().scaledToFit().padding(16)
            } else if !frames.isEmpty {
                ProductSequence(frames: frames, reduceMotion: reduced)
                    .scaleEffect(raised || reduced ? 1 : 0.84)
                    .offset(y: raised || reduced ? 0 : 8)
                    .rotationEffect(.degrees(raised || reduced || product.animated ? 0 : -9))
            }
        }
        .shadow(color: .black.opacity(0.16), radius: compact ? 1 : 5, y: compact ? 1 : 6)
        .frame(width: compact ? 52 : 180, height: compact ? 52 : 180)
        .task {
            let loader = Task.detached(priority: .userInitiated) { [product] in product.frames() }
            let loaded = await withTaskCancellationHandler(operation: { await loader.value }, onCancel: { loader.cancel() })
            guard !Task.isCancelled else { return }
            frames = loaded
            missing = loaded.isEmpty
            await Task.yield()
            withAnimation(reduced ? nil : .spring(response: 0.64, dampingFraction: 0.81).delay(0.08)) {
                raised = true
            }
        }
    }
}

extension BTDevice {
    private var artworkKey: String { "headphoneArt." + address }

    func overrideArt(defaults: UserDefaults = .standard) -> Headphone? {
        defaults.string(forKey: artworkKey).flatMap(Headphone.init(rawValue:))
    }

    func artwork(defaults: UserDefaults = .standard) -> Headphone? {
        overrideArt(defaults: defaults) ?? Headphone.match(name)
    }

    func setArtwork(_ value: Headphone?, defaults: UserDefaults = .standard) {
        defaults.set(value?.rawValue, forKey: artworkKey)
    }
}
