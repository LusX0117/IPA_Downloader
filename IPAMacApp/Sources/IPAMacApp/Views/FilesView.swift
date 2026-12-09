import SwiftUI

@MainActor
struct FilesView: View {
    @ObservedObject var state: AppState
    @State private var fileToDelete: IPAFile?

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading) {
                    Text("本地 IPA").font(.title2.weight(.semibold))
                    Text(state.settings.outputDirectory)
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button("打开目录") { state.openDownloadsFolder() }
                Button("刷新") { state.refreshLocalFiles() }
            }
            .padding(16)

            if state.localFiles.isEmpty {
                Spacer()
                Image(systemName: "folder").font(.system(size: 42)).foregroundStyle(.tertiary)
                Text("还没有下载 IPA").foregroundStyle(.secondary)
                Text("到「搜索与下载」里找一个应用开始吧。").font(.caption).foregroundStyle(.tertiary)
                Spacer()
            } else {
                List(state.localFiles) { file in
                    HStack(spacing: 12) {
                        Image(systemName: "doc.zipper").font(.title2).foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(file.name).font(.subheadline.weight(.medium))
                            Text("版本 \(file.versionText) · 最低 iOS \(file.minIOSText)")
                                .font(.caption).foregroundStyle(.secondary)
                            Text("\(file.sizeText) · \(file.dateText)").font(.caption).foregroundStyle(.tertiary)
                        }
                        Spacer()
                        Button("AirDrop") { state.shareViaAirDrop(file) }
                        Button("Finder") { state.revealInFinder(file) }
                        Button(role: .destructive) { fileToDelete = file } label: {
                            Image(systemName: "trash")
                        }
                        .buttonStyle(.borderless)
                        .help("删除此 IPA 文件")
                    }
                    .padding(.vertical, 4)
                }
                .listStyle(.inset)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("AirDrop 使用说明").font(.caption.weight(.semibold))
                Text("点击 AirDrop 后选择附近的 iPhone。IPA 到达「文件」App 后能否直接安装，取决于 iOS 版本与签名方式。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(16)
            .background(.regularMaterial)
        }
        .alert("删除 IPA", isPresented: Binding(
            get: { fileToDelete != nil },
            set: { if !$0 { fileToDelete = nil } }
        )) {
            Button("取消", role: .cancel) { fileToDelete = nil }
            Button("删除", role: .destructive) {
                if let file = fileToDelete { state.deleteLocalFile(file) }
                fileToDelete = nil
            }
        } message: {
            Text("确定删除「\(fileToDelete?.name ?? "")」吗？文件会从磁盘移除，此操作不可恢复。")
        }
    }
}
