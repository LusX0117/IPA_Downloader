import SwiftUI

@MainActor
struct VersionSheet: View {
    let app: StoreApp
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 12) {
                AppIconTile(name: app.name, seed: app.appID, size: 46)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(app.name) 可用版本")
                        .font(.headline)
                    Text("按发布时间倒序，最多显示 20 个")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("关闭") { dismiss() }
                    .controlSize(.small)
                    .keyboardShortcut(.cancelAction)
            }

            Group {
                if state.isLoadingVersions {
                    VStack(spacing: 12) {
                        ProgressView().controlSize(.small)
                        Text("正在读取版本元数据…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if state.versions.isEmpty {
                    EmptyStateView(
                        systemImage: "tray",
                        title: "没有找到可用版本",
                        message: "该应用暂时没有可列出的历史版本。"
                    )
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(state.versions) { version in
                                VersionRow(version: version) {
                                    state.startDownload(app: app, version: version)
                                    dismiss()
                                }
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                    .fill(AppTheme.canvas.opacity(0.5))
            )
        }
        .padding(20)
        .frame(minWidth: 640, minHeight: 480)
    }
}

@MainActor
private struct VersionRow: View {
    let version: VersionOption
    let onDownload: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(AppTheme.brandStart.opacity(0.10))
                Image(systemName: "tag")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(AppTheme.brandStart)
            }
            .frame(width: 32, height: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(version.displayVersion.isEmpty ? "ID \(version.externalVersionID)" : version.displayVersion)
                    .font(.subheadline.weight(.semibold))
                Text("最低 iOS \(version.minimumOSVersion)" + (version.releaseDate.isEmpty ? "" : " · \(version.releaseDate)"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            Button {
                onDownload()
            } label: {
                Label("下载", systemImage: "arrow.down")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .tint(AppTheme.brandStart)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                .fill(AppTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusSmall, style: .continuous)
                .stroke(AppTheme.hairline, lineWidth: 1)
        )
    }
}
