import Foundation

/// 一个已保存的 Apple 账号档案。
///
/// ipatool-cpp 通过 HOME 环境变量定位 `~/.ipatool` 账号状态目录，
/// 因此每个账号分配一个独立 HOME 子目录即可实现多账号并存与一键切换，
/// 无需复制凭据文件，也不会互相干扰。
struct AccountProfile: Codable, Identifiable, Hashable {
    /// 稳定标识：登录邮箱的小写形式（也是 HOME 子目录名的基础）。
    let id: String
    var email: String?
    var name: String?
    /// App Store 区服代码，例如 US / JP / CN。登录成功后自动识别。
    var storefront: String?
    /// 该账号独立 HOME 目录相对于账号根目录的名称。
    var homeFolder: String
    var addedAt: Date

    var displayName: String {
        name ?? email ?? id
    }

    var regionLabel: String {
        storefront ?? "—"
    }

    init(
        id: String,
        email: String? = nil,
        name: String? = nil,
        storefront: String? = nil,
        homeFolder: String? = nil,
        addedAt: Date = Date()
    ) {
        self.id = id
        self.email = email
        self.name = name
        self.storefront = storefront
        self.homeFolder = homeFolder ?? Self.safeFolderName(from: id)
        self.addedAt = addedAt
    }

    /// 将邮箱/标识转成安全的目录名。
    static func safeFolderName(from value: String) -> String {
        let allowed = value.lowercased().map { ch -> String in
            if ch.isLetter || ch.isNumber || ch == "." || ch == "_" || ch == "-" {
                return String(ch)
            }
            return "_"
        }.joined()
        return allowed.isEmpty ? "account" : allowed
    }
}
