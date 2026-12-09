import Foundation

struct VersionListResponse: Decodable {
    let externalVersionIdentifiers: [String]
    let success: Bool?
}

struct VersionOption: Identifiable, Hashable, Decodable {
    let externalVersionID: String
    let displayVersion: String
    let releaseDate: String
    let minimumOSVersion: String
    let supportedPlatforms: [String]?

    enum CodingKeys: String, CodingKey {
        case externalVersionID
        case displayVersion
        case releaseDate
        case minimumOSVersion
        case supportedPlatforms
    }

    var id: String { externalVersionID }

    init(externalVersionID: String,
         displayVersion: String,
         releaseDate: String,
         minimumOSVersion: String,
         supportedPlatforms: [String]? = nil) {
        self.externalVersionID = externalVersionID
        self.displayVersion = displayVersion
        self.releaseDate = releaseDate
        self.minimumOSVersion = minimumOSVersion
        self.supportedPlatforms = supportedPlatforms
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        externalVersionID = try container.decodeIfPresent(String.self, forKey: .externalVersionID) ?? ""
        displayVersion = try container.decodeIfPresent(String.self, forKey: .displayVersion) ?? ""
        releaseDate = try container.decodeIfPresent(String.self, forKey: .releaseDate) ?? ""
        minimumOSVersion = try container.decodeIfPresent(String.self, forKey: .minimumOSVersion) ?? "NA"
        supportedPlatforms = try container.decodeIfPresent([String].self, forKey: .supportedPlatforms)
    }

    /// 元数据读取失败时的占位项，保证版本列表不缺失条目。
    static func placeholder(externalVersionID: String) -> VersionOption {
        VersionOption(
            externalVersionID: externalVersionID,
            displayVersion: "ID \(externalVersionID)",
            releaseDate: "",
            minimumOSVersion: "NA"
        )
    }
}
