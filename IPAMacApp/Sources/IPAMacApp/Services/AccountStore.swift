import Foundation

/// 管理多个账号档案及其独立的 ipatool HOME 目录。
///
/// 目录结构（位于 Application Support）：
///   Accounts/
///     profiles.json         账号列表（不含密码/凭据）
///     homes/
///       <homeFolder>/.ipatool/...   每个账号独立的 ipatool 状态
enum AccountStore {
    private static let service = "com.local.ipadownloader.mac"
    private static let profilesKey = "ipa.accounts"

    private static var root: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support")
        let dir = base.appendingPathComponent("IPA Studio/Accounts", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private static var homesRoot: URL {
        let dir = root.appendingPathComponent("homes", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 读取已保存的账号档案列表。
    static func load() -> [AccountProfile] {
        guard let data = UserDefaults.standard.data(forKey: profilesKey),
              let list = try? JSONDecoder().decode([AccountProfile].self, from: data) else {
            return []
        }
        return list
    }

    /// 保存账号档案列表。
    static func save(_ profiles: [AccountProfile]) {
        guard let data = try? JSONEncoder().encode(profiles) else { return }
        UserDefaults.standard.set(data, forKey: profilesKey)
    }

    /// 某账号独立 HOME 目录的绝对路径（ipatool 会在其中读写 `.ipatool`）。
    static func homeURL(for profile: AccountProfile) -> URL {
        homeURL(forFolder: profile.homeFolder)
    }

    /// 按目录名获取/创建账号 HOME 目录。
    static func homeURL(forFolder folder: String) -> URL {
        let dir = homesRoot.appendingPathComponent(folder, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// 把旧版本真实 HOME 下的 `.ipatool` 状态复制到新账号目录，免于重新登录。
    static func copyLegacyState(to profile: AccountProfile) {
        let source = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".ipatool")
        let targetHome = homeURL(for: profile)
        let target = targetHome.appendingPathComponent(".ipatool")
        guard FileManager.default.fileExists(atPath: source.path) else { return }
        try? FileManager.default.removeItem(at: target)
        try? FileManager.default.copyItem(at: source, to: target)
    }

    /// 新建账号时分配一个尚未占用的 HOME 目录名。
    static func availableHomeFolder(for id: String) -> String {
        let base = AccountProfile.safeFolderName(from: id)
        var candidate = base
        var index = 2
        while FileManager.default.fileExists(atPath: homesRoot.appendingPathComponent(candidate).path) {
            candidate = "\(base)-\(index)"
            index += 1
        }
        return candidate
    }

    /// 删除账号的独立 HOME 目录（连同其中的凭据）。
    static func removeHome(for profile: AccountProfile) {
        let dir = homesRoot.appendingPathComponent(profile.homeFolder, isDirectory: true)
        try? FileManager.default.removeItem(at: dir)
    }

    // MARK: - 每个账号的 keychain passphrase

    private static func passphraseKey(for id: String) -> String {
        "passphrase:\(id)"
    }

    static func savePassphrase(_ value: String, for id: String) {
        guard !value.isEmpty else { return }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: passphraseKey(for: id)
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: Data(value.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let add = SecItemAdd(query.merging(attributes) { _, new in new } as CFDictionary, nil)
        if add == errSecDuplicateItem {
            SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        }
    }

    static func loadPassphrase(for id: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: passphraseKey(for: id),
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func deletePassphrase(for id: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: passphraseKey(for: id)
        ]
        SecItemDelete(query as CFDictionary)
    }
}
