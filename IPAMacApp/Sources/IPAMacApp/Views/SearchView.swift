import SwiftUI

@MainActor
struct SearchView: View {
    @ObservedObject var state: AppState

    var body: some View {
        VStack(spacing: 0) {
            AccountBar(state: state)

            HStack(spacing: 8) {
                TextField("应用名称、App Store 链接或 App ID（多个用逗号分隔）", text: $state.searchText)
                    .textFieldStyle(.roundedBorder)
                Button("搜索") { Task { await state.search() } }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)

            DownloadProgressBar(state: state)

            List(state.results) { app in
                SearchResultRow(app: app, state: state)
                    .padding(.vertical, 4)
            }
            .listStyle(.inset)

            HStack {
                Button("下载选中最新版（\(state.selectedIDs.count)）") { state.startDownloadSelected() }
                    .disabled(state.selectedIDs.isEmpty || state.account == nil || state.isBusy)
                Button("清空选择") { state.selectedIDs.removeAll() }
                    .disabled(state.selectedIDs.isEmpty)
                Spacer()
                Text("共 \(state.results.count) 个结果").font(.caption).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)

            LogPanel(state: state)
        }
    }
}

@MainActor
private struct SearchResultRow: View {
    let app: StoreApp
    @ObservedObject var state: AppState

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Toggle("", isOn: Binding(
                get: { state.selectedIDs.contains(app.id) },
                set: { enabled in
                    if enabled { state.selectedIDs.insert(app.id) } else { state.selectedIDs.remove(app.id) }
                }
            ))
            .labelsHidden()
            .toggleStyle(.checkbox)

            VStack(alignment: .leading, spacing: 4) {
                Text(app.name).font(.headline)
                Text(app.bundleID.isEmpty ? "ID \(app.appID)" : "ID \(app.appID) · \(app.bundleID)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(app.version.isEmpty ? StoreApp.placeholderVersion : app.version)
                .font(.caption).monospacedDigit().foregroundStyle(.secondary)

            Button("下载最新版") { state.startDownload(app: app, version: nil) }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(state.account == nil || state.isBusy)

            Button("选版本") { Task { await state.loadVersions(for: app) } }
                .controlSize(.small)
        }
    }
}

/// 下载进行中显示进度条；其他忙碌状态（搜索、登录）显示简单提示。
@MainActor
private struct DownloadProgressBar: View {
    @ObservedObject var state: AppState

    var body: some View {
        if let task = state.activeTask {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("正在下载 \(task.app.name)").font(.caption.weight(.medium))
                    Spacer()
                    if !task.speedDescription.isEmpty {
                        Text(task.speedDescription).font(.caption).foregroundStyle(.tertiary)
                    }
                    Button("取消") { state.cancelDownload(id: task.id) }.controlSize(.small)
                }
                ProgressView(value: task.progress)
                    .progressViewStyle(.linear)
                HStack {
                    Text(task.progressDescription).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(task.message).font(.caption).foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
        } else if state.isBusy {
            HStack(spacing: 8) {
                ProgressView().controlSize(.small)
                Text(state.busyTitle).font(.caption).foregroundStyle(.secondary)
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
        }
    }
}
