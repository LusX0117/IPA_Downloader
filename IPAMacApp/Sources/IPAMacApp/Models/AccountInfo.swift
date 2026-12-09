import Foundation

struct AccountInfo: Decodable, Equatable {
    let email: String?
    let name: String?
    let storefront: String?
    let success: Bool

    var displayName: String {
        name ?? email ?? "已登录"
    }
}

struct IpatoolErrorResponse: Decodable {
    let success: Bool?
    let error: String?
}
