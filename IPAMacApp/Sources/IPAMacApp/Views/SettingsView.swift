import SwiftUI
import AppKit

@MainActor
struct SettingsView: View {
    @ObservedObject var state: AppState

    var body: some View {
        Form {
            Section("下载") {
                HStack {
                    TextField("下载目录", text: Binding(
                        get: { state.settings.outputDirectory },
                        set: { state.settings.outputDirectory = $0 }
                    ))
                    .textFieldStyle(.roundedBorder)
                    Button("选择…") { chooseDirectory() }
                }
                Toggle("文件名包含 App ID", isOn: Binding(
                    get: { state.settings.includeAppID },
                    set: { state.settings.includeAppID = $0 }
                ))
                Toggle("文件名包含最低 iOS 版本", isOn: Binding(
                    get: { state.settings.includeMinIOS },
                    set: { state.settings.includeMinIOS = $0 }
                ))
                Toggle("文件名包含 Apple 账号", isOn: Binding(
                    get: { state.settings.includeAccount },
                    set: { state.settings.includeAccount = $0 }
                ))
                Button("在 Finder 中打开下载目录") { state.openDownloadsFolder() }
            }

            Section("运行环境") {
                LabeledContent("系统代理") {
                    Text(SystemProxy.url()?.absoluteString ?? "未检测到").foregroundStyle(.secondary)
                }
                LabeledContent("下载引擎") {
                    Text(state.client == nil ? "未找到 ipatool-cpp-arm64" : "ipatool-cpp 1.3.7 · Apple Silicon")
                        .foregroundStyle(state.client == nil ? .red : .secondary)
                }
                LabeledContent("数据存储") {
                    Text("Apple 凭据由 ipatool 管理；口令存于本机钥匙串").foregroundStyle(.secondary)
                }
            }

            Section("关于") {
                Text("本应用是 IPA Downloader 4.6.4 脚本的原生 macOS 界面版本，复用项目内置的下载引擎，支持搜索、版本选择和 AirDrop 分享 IPA。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .padding()
        .onChange(of: state.settings) { _ in state.saveSettings() }
    }

    private func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "选择"
        panel.begin { response in
            guard response == .OK, let url = panel.url else { return }
            Task { @MainActor in
                state.settings.outputDirectory = url.path
                state.saveSettings()
            }
        }
    }
}
