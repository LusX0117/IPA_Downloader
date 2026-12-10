import Foundation

struct StoreApp: Identifiable, Hashable, Decodable {
    let appID: Int
    let name: String
    let bundleID: String
    let version: String
    let price: Double

    enum CodingKeys: String, CodingKey {
        case appID = "id"
        case name
        case bundleID
        case version
        case price
    }

    var id: Int { appID }

    /// 搜索结果里的版本号可能是占位符，下载时需要回退为 latest。
    var resolvedVersionLabel: String {
        version.isEmpty || version == Self.placeholderVersion ? "latest" : version
    }

    static let placeholderVersion = "—"

    init(appID: Int, name: String, bundleID: String, version: String, price: Double = 0) {
        self.appID = appID
        self.name = name
        self.bundleID = bundleID
        self.version = version
        self.price = price
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        appID = try container.decode(Int.self, forKey: .appID)
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "未命名应用"
        bundleID = try container.decodeIfPresent(String.self, forKey: .bundleID) ?? ""
        version = try container.decodeIfPresent(String.self, forKey: .version) ?? ""
        price = try container.decodeIfPresent(Double.self, forKey: .price) ?? 0
    }
}

struct SearchResponse: Decodable {
    let apps: [StoreApp]
    let count: Int?
}

extension StoreApp {
    /// 从 App Store 链接或纯数字中提取 App ID。
    static func extractAppID(from text: String) -> Int? {
        if let range = text.range(of: #"id(\d{6,})"#, options: .regularExpression) {
            let value = String(text[range].dropFirst(2))
            return Int(value)
        }
        if text.allSatisfy(\.isNumber), let value = Int(text), value >= 100_000 {
            return value
        }
        return nil
    }
}
