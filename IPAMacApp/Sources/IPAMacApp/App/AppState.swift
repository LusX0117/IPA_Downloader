import Foundation
import SwiftUI

/// 应用全局状态。按职责拆分到多个扩展文件：
/// - `AppState+Account.swift`：登录态检查、登录、登出
/// - `AppState+Search.swift`：搜索与版本列表
/// - `AppState+Download.swift`：下载队列与进度
/// - `AppState+Files.swift`：本地文件、分享、设置
@MainActor
final class AppState: ObservableObject {
    // 账号
    @Published var account: AccountInfo?
    /// 所有已保存的账号档案（多账号）。
    @Published var accounts: [AccountProfile] = AccountStore.load()
    /// 当前激活账号的 id（邮箱小写）。nil 表示尚未选择。
    @Published var activeAccountID: String?
    @Published var isCheckingAuth = true
    @Published var showLogin = false
    @Published var showAccountManager = false
    @Published var twoFactorRequired = false

    // 登录两阶段流程的临时凭据；供 AppState+Account.swift 访问，故不用 private。
    var pendingEmail: String?
    var pendingPassword: String?
    var pendingPassphrase: String?
    var pendingRemember = false
    /// 新增账号时使用的独立 HOME 目录（登录期间先分配好）。
    var pendingHome: URL?
    /// 登录完成后要保存为档案的 HOME 目录名。
    var pendingHomeFolder: String?

    // 搜索与版本
    @Published var searchText = ""
    @Published var results: [StoreApp] = []
    @Published var selectedIDs: Set<Int> = []
    @Published var versionApps: StoreApp?
    @Published var versions: [VersionOption] = []
    @Published var isLoadingVersions = false

    // 下载
    @Published var downloadTasks: [DownloadTask] = []
    @Published var activeTaskID: UUID?
    @Published var completedFile: IPAFile?

    // 通用
    @Published var isBusy = false
    @Published var busyTitle = ""
    @Published var logs: [String] = []
    @Published var localFiles: [IPAFile] = []
    @Published var settings = AppSettings.load()
    @Published var errorMessage: String?

    let client: IpatoolClient?

    // 下载队列的内部调度状态。跨文件扩展需要访问，因此放在主类中。
    var queueTask: Task<Void, Never>?
    var activeWorkTask: Task<Void, Never>?
    var cancelledTaskIDs: Set<UUID> = []

    static let progressSampleInterval: TimeInterval = 0.5
    static let progressPollInterval: UInt64 = 200_000_000

    var activeTask: DownloadTask? {
        guard let activeTaskID else { return nil }
        return downloadTasks.first { $0.id == activeTaskID }
    }

    // MARK: - 多账号

    /// 当前激活的账号档案。
    var activeProfile: AccountProfile? {
        guard let activeAccountID else { return nil }
        return accounts.first { $0.id == activeAccountID }
    }

    /// 当前账号的独立 HOME（ipatool 状态目录），nil 表示使用真实 HOME。
    var activeHome: URL? {
        guard let profile = activeProfile else { return nil }
        return AccountStore.homeURL(for: profile)
    }

    /// 当前账号的钥匙串口令。
    var activePassphrase: String? {
        guard let id = activeAccountID else { return nil }
        return AccountStore.loadPassphrase(for: id)
    }

    init() {
        self.client = IpatoolLocator.url().map { IpatoolClient(executable: $0) }
        if activeAccountID == nil {
            activeAccountID = accounts.first?.id
        }
    }

    // MARK: - 初始化

    func initialize() async {
        await migrateLegacyAccountIfNeeded()
        await checkAuth()
        refreshLocalFiles()
    }

    // MARK: - 日志

    func appendLog(_ message: String) {
        logs.append("[\(DateFormat.time(Date()))] \(message)")
        if logs.count > Self.maxLogLines {
            logs.removeFirst(logs.count - Self.maxLogLines)
        }
    }

    func copyLogs() {
        guard !logs.isEmpty else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(logs.joined(separator: "\n"), forType: .string)
    }

    private static let maxLogLines = 200
}
