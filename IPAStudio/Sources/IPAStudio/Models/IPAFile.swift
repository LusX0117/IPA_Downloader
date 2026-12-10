import Foundation

struct IPAFile: Identifiable, Hashable {
    let url: URL

    var id: String { url.path }
    var name: String { url.lastPathComponent }

    var byteSize: Int64 {
        (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? NSNumber)?.int64Value ?? 0
    }

    var sizeText: String { ByteFormat.fileSize(byteSize) }

    var dateText: String {
        let date = try? FileManager.default.attributesOfItem(atPath: url.path)[.modificationDate] as? Date
        return DateFormat.medium(date ?? nil)
    }

    /// 命名规则为 `应用名_[id]版本_[平台_最低iOS+]_[账号].ipa`，
    /// 版本号与最低 iOS 通过平台标记定位，避免应用名本身含下划线时取错段。
    private var nameComponents: [String] {
        name.replacingOccurrences(of: ".ipa", with: "").components(separatedBy: "_")
    }

    private var platformIndex: Int? {
        nameComponents.firstIndex { $0 == "iOS" || $0 == "iPadOS" }
    }

    var versionText: String {
        let components = nameComponents
        if let platformIndex, platformIndex >= 2 {
            return components[platformIndex - 1]
        }
        return components.count > 1 ? components[1] : "—"
    }

    var minIOSText: String {
        let components = nameComponents
        if let platformIndex, platformIndex + 1 < components.count {
            return components[platformIndex + 1].replacingOccurrences(of: "+", with: "")
        }
        return "—"
    }
}
