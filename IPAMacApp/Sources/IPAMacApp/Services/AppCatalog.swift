import Foundation

/// 读取随应用打包的本地应用清单（`名称: AppID` 每行一条），用于补充搜索结果。
enum AppCatalog {
    static func search(_ term: String) -> [StoreApp] {
        guard let url = Bundle.main.url(forResource: "AppsList", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return [] }

        let needle = term.lowercased()
        var matches: [StoreApp] = []
        for line in text.split(separator: "\n") {
            let parts = line.split(separator: ":", maxSplits: 1)
            guard parts.count == 2,
                  let id = Int(parts[1].trimmingCharacters(in: .whitespacesAndNewlines)),
                  id >= 100_000 else { continue }
            let name = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            guard name.lowercased().contains(needle) else { continue }
            matches.append(StoreApp(appID: id, name: name, bundleID: "", version: StoreApp.placeholderVersion))
        }
        return matches
    }
}
