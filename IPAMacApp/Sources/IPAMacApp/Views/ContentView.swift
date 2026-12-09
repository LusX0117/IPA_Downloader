import SwiftUI
import AppKit

@MainActor
struct ContentView: View {
    @StateObject private var state = AppState()
    @State private var selection: SidebarItem? = .search

    enum SidebarItem: String, Hashable {
        case search
        case files
        case settings
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selection) {
                Label("搜索与下载", systemImage: "magnifyingglass").tag(SidebarItem.search)
                Label("本地 IPA", systemImage: "folder").tag(SidebarItem.files)
                Label("设置", systemImage: "gearshape").tag(SidebarItem.settings)
            }
            .listStyle(.sidebar)
            .frame(minWidth: 190)
        } detail: {
            Group {
                switch selection {
                case .files: FilesView(state: state)
                case .settings: SettingsView(state: state)
                default: SearchView(state: state)
                }
            }
            .frame(minWidth: 760, minHeight: 600)
        }
        .sheet(isPresented: $state.showLogin) { LoginView(state: state) }
        .sheet(item: $state.versionApps) { app in VersionSheet(app: app, state: state) }
        .sheet(item: $state.completedFile) { file in DownloadCompleteSheet(file: file, state: state) }
        .alert("提示", isPresented: Binding(
            get: { state.errorMessage != nil },
            set: { if !$0 { state.errorMessage = nil } }
        )) {
            Button("好", role: .cancel) { state.errorMessage = nil }
        } message: {
            Text(state.errorMessage ?? "")
        }
        .task { await state.initialize() }
    }
}
