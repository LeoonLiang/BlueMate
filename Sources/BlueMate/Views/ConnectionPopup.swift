import SwiftUI

extension View {
    @ViewBuilder func glassSurface(radius: CGFloat) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        if #available(macOS 26, *) {
            self.background { Color.clear.glassEffect(.regular, in: shape) }
        } else {
            self.background(.regularMaterial, in: shape)
                .overlay(shape.strokeBorder(.primary.opacity(0.1)))
        }
    }
}

struct BatteryStrip: View {
    let device: BTDevice
    var body: some View {
        HStack(spacing: 8) {
            ForEach(device.batteries, id: \.label) { level in
                HStack(spacing: 3) {
                    if !level.label.isEmpty {
                        Text(L10n.tr(level.label)).foregroundStyle(.secondary)
                            .lineLimit(1).minimumScaleFactor(0.65)
                    }
                    Text("\(level.percent)%").monospacedDigit()
                        .lineLimit(1).minimumScaleFactor(0.65)
                    Image(systemName: "battery.\(Int((Double(level.percent) / 25).rounded()) * 25)percent")
                        .foregroundStyle(level.percent <= 20 ? Color.red : Color.green)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel([level.label.isEmpty ? nil : L10n.tr(level.label), "\(level.percent)%"].compactMap { $0 }.joined(separator: " "))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.65)
    }
}

struct ConnectionView: View {
    let device: BTDevice
    let product: ArtProduct?
    let artURL: URL?
    let compact: Bool
    let preview: Bool
    let close: () -> Void

    private var title: some View {
        Text(preview && compact ? L10n.trf("预览 · %@", device.name) : device.name).font(compact ? .headline : .title2.bold())
            .lineLimit(1).truncationMode(.middle)
    }

    private var status: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            Text(L10n.tr(preview ? "连接预览" : "已连接")).foregroundStyle(.secondary)
        }
        .font(.callout)
    }

    @ViewBuilder private var artwork: some View {
        if let product, let artURL {
            HeadphoneArt(product: product, fileURL: artURL, compact: compact, symbol: device.iconName)
                .id(product.id + "|" + artURL.path)
        } else {
            symbol
        }
    }

    private var symbol: some View {
        ZStack {
            Circle().fill(.tint.opacity(0.11))
            if !compact, device.batteries.count == 1, let level = device.batteries.first {
                Circle().strokeBorder(.secondary.opacity(0.13), lineWidth: 5)
                Circle().inset(by: 2.5).trim(from: 0, to: CGFloat(level.percent) / 100)
                    .stroke(level.percent <= 20 ? Color.red : .green, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            } else {
                Circle().strokeBorder(.tint.opacity(0.15), lineWidth: 1)
            }
            Image(systemName: device.iconName)
                .resizable().scaledToFit().symbolRenderingMode(.hierarchical)
                .foregroundStyle(.tint).padding(compact ? 9 : 23)
        }
        .frame(width: compact ? 46 : 122, height: compact ? 46 : 122)
    }

    private var dismiss: some View {
        Button(action: close) {
            Image(systemName: "xmark").font(.caption.bold()).foregroundStyle(.secondary)
                .frame(width: 22, height: 22).background(.secondary.opacity(0.12), in: Circle())
        }
        .buttonStyle(.plain).accessibilityLabel(L10n.tr("关闭提醒"))
    }

    var body: some View {
        if compact {
            HStack(spacing: 12) {
                artwork
                VStack(alignment: .leading, spacing: 4) {
                    title
                    if device.batteries.isEmpty { status }
                    else { BatteryStrip(device: device).font(.caption) }
                }
                Spacer(minLength: 0)
                dismiss
            }
            .padding(.horizontal, 16).frame(width: 342, height: 78)
            .glassSurface(radius: 39)
        } else {
            VStack(spacing: 6) {
                title.padding(.horizontal, 44)
                status
                artwork.padding(.vertical, 6)
                BatteryStrip(device: device).font(.callout.weight(.medium))
                    .frame(height: 20)
                    .animation(.easeInOut(duration: 0.2), value: device.batteries)
            }
            .frame(width: 338, height: 318)
            .overlay(alignment: .topLeading) { dismiss.padding(15) }
            .glassSurface(radius: 32)
        }
    }
}

@MainActor
private final class Presentation: ObservableObject {
    @Published var device: BTDevice
    @Published var closing = false
    let product: ArtProduct?
    let artURL: URL?
    init(_ device: BTDevice, product: ArtProduct?, artURL: URL?) {
        self.device = device
        self.product = product
        self.artURL = artURL
    }
}

private struct AnimatedPopup: View {
    @ObservedObject var presentation: Presentation
    let compact: Bool
    let close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduced
    @State private var entered = false

    var body: some View {
        let visible = entered && !presentation.closing
        ConnectionView(device: presentation.device, product: presentation.product, artURL: presentation.artURL,
                       compact: compact, preview: presentation.device.id.isEmpty, close: close)
            .scaleEffect(visible || reduced ? 1 : compact ? 0.92 : 0.89)
            .offset(x: visible || reduced || !compact ? 0 : 20, y: visible || reduced || compact ? 0 : 28)
            .opacity(visible ? 1 : 0)
            .animation(reduced ? .easeOut(duration: 0.13) : .spring(response: 0.48, dampingFraction: 0.86), value: entered)
            .animation(.easeIn(duration: 0.2), value: presentation.closing)
            .onAppear { DispatchQueue.main.async { entered = true } }
    }
}

@MainActor
final class ConnectionPopup {
    static let displayDuration: TimeInterval = 4

    var appearance: NSAppearance? {
        didSet { panel?.appearance = appearance }
    }
    private let artwork: ArtworkStore
    private var panel: NSPanel?
    private var queue: [BTDevice] = []
    private var active: Presentation?
    private var timeout: Task<Void, Never>?

    init(artwork: ArtworkStore) {
        self.artwork = artwork
    }

    func update(_ devices: [BTDevice], added: [String], style: PopupStyle) {
        queue = queue.compactMap { item in devices.first { $0.id == item.id } }
        queue.removeAll { added.contains($0.id) }
        queue += devices.filter { added.contains($0.id) && $0.id != active?.device.id }
        if let active, !active.device.id.isEmpty {
            guard let latest = devices.first(where: { $0.id == active.device.id }) else {
                dismiss(style)
                return
            }
            if latest != active.device { active.device = latest }
        }
        showNext(style)
    }

    func preview(style: PopupStyle, product: ArtProduct) {
        let levels = product.title.contains("AirPods") && !product.title.contains("Max")
            ? [Battery("左","82"), Battery("右","79"), Battery("盒","65")] : [Battery("", "82")]
        let sample = BTDevice(address: "", name: product.title, connected: true, minorType: "Headphones",
                              services: ["A2DP"], batteries: levels.compactMap { $0 })
        dismiss(.off)
        present(sample, product: product, artURL: artwork.fileURL(for: product), style: style)
    }

    func clear() {
        queue.removeAll()
        dismiss(.off)
    }

    private func fadeOut(_ style: PopupStyle) {
        guard let active, !active.closing else { return }
        active.closing = true
        timeout?.cancel()
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(215))
            if !Task.isCancelled { self?.dismiss(style) }
        }
    }

    private func dismiss(_ style: PopupStyle) {
        timeout?.cancel()
        panel?.orderOut(nil)
        panel = nil
        active = nil
        showNext(style)
    }

    private func showNext(_ style: PopupStyle) {
        guard style != .off, active == nil, !queue.isEmpty else { return }
        let device = queue.removeFirst()
        let product = artwork.artwork(for: device)
        present(device, product: product, artURL: product.flatMap { artwork.fileURL(for: $0) }, style: style)
    }

    /// 跟随鼠标所在屏幕，避免多显示器时总是弹在主屏。
    private static func targetScreen() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens.first
    }

    private func present(_ device: BTDevice, product: ArtProduct?, artURL: URL?, style: PopupStyle) {
        guard style != .off, let screen = Self.targetScreen() else { return }
        let compact = style == .compact
        let popup = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        popup.appearance = appearance
        popup.isOpaque = false
        popup.backgroundColor = .clear
        popup.hasShadow = true
        popup.level = .statusBar
        popup.hidesOnDeactivate = false
        popup.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let presentation = Presentation(device, product: product, artURL: artURL)
        let host = NSHostingView(rootView: AnimatedPopup(presentation: presentation, compact: compact) { [weak self] in
            self?.fadeOut(style)
        })
        let size = host.fittingSize
        let frame = screen.visibleFrame
        popup.contentView = host
        popup.setFrame(NSRect(x: compact ? frame.maxX - size.width - 16 : frame.midX - size.width / 2,
                              y: compact ? frame.maxY - size.height - 16 : frame.midY - size.height / 2,
                              width: size.width, height: size.height), display: true)
        popup.orderFrontRegardless()
        panel = popup
        active = presentation
        timeout = Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.displayDuration))
            if !Task.isCancelled { self?.fadeOut(style) }
        }
    }
}
