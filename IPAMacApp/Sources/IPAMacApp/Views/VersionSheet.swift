import SwiftUI

@MainActor
struct VersionSheet: View {
    let app: StoreApp
    @ObservedObject var state: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading) {
                    Text("\(app.name) 可用版本").font(.headline)
                    Text("按发布时间倒序，最多显示 20 个").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("关闭") { dismiss() }
            }

            if state.isLoadingVersions {
                ProgressView("正在读取版本元数据…")
                Spacer()
            } else {
                List(state.versions) { version in
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(version.displayVersion.isEmpty ? "ID \(version.externalVersionID)" : version.displayVersion)
                                .font(.subheadline.weight(.medium))
                            Text("最低 iOS \(version.minimumOSVersion)" + (version.releaseDate.isEmpty ? "" : " · \(version.releaseDate)"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("下载") {
                            state.startDownload(app: app, version: version)
                            dismiss()
                        }
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.inset)
            }
        }
        .padding(16)
        .frame(minWidth: 600, minHeight: 460)
    }
}
