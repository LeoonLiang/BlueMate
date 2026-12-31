import SwiftUI
import ImageIO

enum ArtworkFrames {
    static func frames(for product: ArtProduct, at url: URL) -> [CGImage] {
        ArtFrameCache.shared.frames(key: cacheKey(product, url)) { load(product, url) }
    }

    static func preload(for product: ArtProduct, at url: URL) {
        guard product.animated else { return }
        Task.detached(priority: .utility) {
            _ = frames(for: product, at: url)
        }
    }

    private static func cacheKey(_ product: ArtProduct, _ url: URL) -> String {
        let values = try? url.resourceValues(forKeys: [.contentModificationDateKey, .fileSizeKey])
        let modified = values?.contentModificationDate?.timeIntervalSince1970 ?? 0
        return "\(product.id)|\(url.path)|\(values?.fileSize ?? 0)|\(modified)|\(product.sha256)"
    }

    private static func load(_ product: ArtProduct, _ url: URL) -> [CGImage] {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
        else { return [] }
        guard product.animated else { return [image] }
        let cell = product.cellSize
        let columns = product.columnsCount
        let count = product.frameCount
        let rows = (count + columns - 1) / columns
        guard columns > 0, cell > 0, count > 1,
              image.width >= columns * cell, image.height >= rows * cell
        else { return [] }

        // Decode the spritesheet once into a bitmap we own, then copy each cell into a
        // compact 360x360 image. Lazy crops of the 2880x2880 source stall Core Animation
        // when it tries to draw each keyframe during the first playback.
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let sheetContext = CGContext(data: nil, width: image.width, height: image.height,
                                           bitsPerComponent: 8, bytesPerRow: image.width * 4,
                                           space: colorSpace,
                                           bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return [] }
        sheetContext.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        guard let sheet = sheetContext.makeImage() else { return [] }

        var frames = [CGImage]()
        frames.reserveCapacity(count)
        for index in 0..<count {
            let rect = CGRect(x: (index % columns) * cell, y: (index / columns) * cell, width: cell, height: cell)
            guard let crop = sheet.cropping(to: rect),
                  let cellContext = CGContext(data: nil, width: cell, height: cell,
                                              bitsPerComponent: 8, bytesPerRow: cell * 4,
                                              space: colorSpace,
                                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
            else { return [] }
            cellContext.draw(crop, in: CGRect(x: 0, y: 0, width: cell, height: cell))
            guard let frame = cellContext.makeImage() else { return [] }
            frames.append(frame)
        }
        return frames
    }
}

/// 解码后的帧序列最近最少使用缓存，避免每次连接弹窗都重新解码整张雪碧图。
private final class ArtFrameCache: @unchecked Sendable {
    static let shared = ArtFrameCache()
    private let lock = NSLock()
    private var storage: [String: [CGImage]] = [:]
    private var usage: [String] = []
    private let capacity = 2

    func frames(key: String, load: () -> [CGImage]) -> [CGImage] {
        lock.lock()
        if let cached = storage[key] {
            touch(key)
            lock.unlock()
            return cached
        }
        lock.unlock()
        let loaded = load()
        guard !loaded.isEmpty else { return [] }
        lock.lock()
        storage[key] = loaded
        touch(key)
        while usage.count > capacity, let evicted = usage.first {
            usage.removeFirst()
            storage[evicted] = nil
        }
        lock.unlock()
        return loaded
    }

    private func touch(_ key: String) {
        usage.removeAll { $0 == key }
        usage.append(key)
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
            motion.fillMode = .both
            motion.isRemovedOnCompletion = false
            view.layer?.add(motion, forKey: "opening")
        }
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {
        if reduceMotion { view.layer?.removeAnimation(forKey: "opening") }
    }
}

struct HeadphoneArt: View {
    let product: ArtProduct
    let fileURL: URL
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
        .task(id: fileURL) {
            let product = product
            let url = fileURL
            let loader = Task.detached(priority: .userInitiated) { ArtworkFrames.frames(for: product, at: url) }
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
