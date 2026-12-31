import AppKit
import SwiftUI

struct UpdateDialogView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            appUpdateCard
        }
        .padding(16)
        .frame(width: 440, height: 430)
        .font(.callout)
        .controlSize(.small)
    }

    private var appUpdateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L10n.tr("应用更新"), systemImage: "arrow.down.circle").font(.callout.weight(.semibold))
                Spacer()
                Text(L10n.trf("版本 %@（%@）", model.updater.currentVersion, model.updater.currentBuild))
                    .foregroundStyle(.secondary).textSelection(.enabled)
            }
            Divider()
            HStack(spacing: 8) {
                updateStatus
                Spacer(minLength: 0)
                updateButton
            }
            if let notes = model.updater.releaseNotes, !notes.isEmpty {
                Divider()
                Text(model.updater.latestTag.map { L10n.trf("更新内容 · %@", $0) } ?? L10n.tr("更新内容"))
                    .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                ScrollView {
                    Text(ReleaseNotesFormatter.attributed(notes))
                        .font(.caption)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: .infinity)
                .scrollIndicators(.hidden)
            }
            Button(L10n.tr("在 GitHub 查看全部版本")) {
                if let url = URL(string: "https://github.com/\(GitHubUpdate.repository)/releases") {
                    NSWorkspace.shared.open(url)
                }
            }
            .buttonStyle(.link).font(.caption)
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder private var updateStatus: some View {
        switch model.updater.state {
        case .idle:
            Text(L10n.tr("从 GitHub 检查新版本并自动安装。")).font(.caption).foregroundStyle(.secondary)
        case .checking:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L10n.tr("正在检查…"))
            }
        case .upToDate:
            Label(L10n.tr("已是最新版本"), systemImage: "checkmark.circle.fill").foregroundStyle(.green).font(.caption)
        case .available(let version, _, _):
            Label(L10n.trf("发现新版本 %@", version), systemImage: "sparkles").font(.callout.weight(.medium))
        case .downloading(let progress):
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(progress.map { L10n.trf("正在下载 %d%%", Int($0 * 100)) } ?? L10n.tr("正在下载…"))
            }
        case .installing:
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(L10n.tr("正在安装并重启…"))
            }
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.red).font(.caption).lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private var updateButton: some View {
        switch model.updater.state {
        case .available:
            Button(L10n.tr("下载并更新")) { model.updater.install() }.buttonStyle(.borderedProminent)
        case .checking, .downloading, .installing:
            EmptyView()
        default:
            Button(L10n.tr("检查更新")) { model.updater.check() }.buttonStyle(.bordered)
        }
    }
}

enum ReleaseNotesFormatter {
    static func attributed(_ markdown: String) -> AttributedString {
        var result = AttributedString()
        for (index, raw) in markdown.components(separatedBy: .newlines).enumerated() {
            if index > 0 { result += AttributedString("\n") }
            let trimmed = raw.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("# ") || trimmed.hasPrefix("## ") || trimmed.hasPrefix("### ") {
                var heading = trimmed
                while heading.hasPrefix("#") { heading.removeFirst() }
                heading = heading.trimmingCharacters(in: .whitespaces)
                var piece = AttributedString(heading)
                piece.font = .callout.weight(.semibold)
                result += piece
            } else if trimmed.hasPrefix("- ") || trimmed.hasPrefix("* ") {
                result += AttributedString("• ")
                result += inline(String(trimmed.dropFirst(2)))
            } else {
                result += inline(trimmed)
            }
        }
        return result
    }

    private static func inline(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}
