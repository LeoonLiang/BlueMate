import SwiftUI

struct ArtworkDialogView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            artworkCard
        }
        .padding(16)
        .frame(width: 440, height: 520)
        .font(.callout)
        .controlSize(.small)
    }

    private var artworkCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.tr("耳机素材"), systemImage: "headphones").font(.callout.weight(.semibold))
                Spacer()
                if model.artwork.loadingCatalog { ProgressView().controlSize(.small) }
                Button {
                    Task { await model.artwork.refreshCatalog() }
                } label: {
                    Image(systemName: "arrow.clockwise").font(.caption)
                }
                .buttonStyle(.plain)
                .disabled(model.artwork.loadingCatalog)
                .help(L10n.tr("刷新素材列表"))
                .accessibilityLabel(L10n.tr("刷新素材列表"))
            }
            Text(L10n.tr("素材由远端提供，按需下载；删除后对应设备使用通用图标。"))
                .font(.caption).foregroundStyle(.secondary)
            if let error = model.artwork.actionError {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.red).font(.caption).lineLimit(2)
            } else if let error = model.artwork.catalogError {
                Label(L10n.trf("刷新失败：%@", error), systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange).font(.caption).lineLimit(2)
            }
            Divider()
            artworkList
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder private var artworkList: some View {
        let products = model.artwork.displayProducts
        if products.isEmpty && model.artwork.loadingCatalog {
            VStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(L10n.tr("正在获取素材列表…")).font(.caption).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if products.isEmpty, let error = model.artwork.catalogError {
            VStack(spacing: 8) {
                Label(L10n.trf("获取素材列表失败：%@", error), systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange).font(.caption).multilineTextAlignment(.center)
                Button(L10n.tr("重试")) { Task { await model.artwork.refreshCatalog() } }.buttonStyle(.bordered)
            }.frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if products.isEmpty {
            Text(L10n.tr("暂无素材")).foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Array(products.enumerated()), id: \.element.id) { index, product in
                        if index > 0 { Divider() }
                        ArtworkRow(product: product)
                    }
                }
            }
            .scrollIndicators(.hidden)
        }
    }
}

struct ArtworkRow: View {
    @EnvironmentObject var model: AppModel
    let product: ArtProduct

    var body: some View {
        let artwork = model.artwork
        let installed = artwork.installedIDs.contains(product.id)
        HStack(spacing: 9) {
            Image(systemName: "headphones")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(installed ? Color.accentColor : .secondary)
                .frame(width: 26, height: 26)
                .background((installed ? Color.accentColor : .secondary).opacity(0.12), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(product.title).font(.system(size: 12, weight: .medium)).lineLimit(1)
                Text(subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
            }
            Spacer(minLength: 0)
            if artwork.downloadingIDs.contains(product.id) {
                ProgressView().controlSize(.small).frame(width: 52)
            } else if installed {
                if artwork.outdatedIDs.contains(product.id) {
                    Button(L10n.tr("更新")) { Task { await artwork.download(product) } }
                        .buttonStyle(.bordered)
                } else {
                    Label(L10n.tr("已安装"), systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green).font(.caption)
                }
                Button(L10n.tr("删除")) { artwork.delete(product) }
                    .buttonStyle(.bordered)
            } else {
                Button(L10n.tr("下载")) { Task { await artwork.download(product) } }
                    .buttonStyle(.borderedProminent)
            }
        }
        .padding(.vertical, 7)
    }

    private var subtitle: String {
        let kind = L10n.tr(product.animated ? "61 帧动画" : "静态配图")
        guard let size = product.size else { return kind }
        return "\(kind) · \(ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file))"
    }
}
