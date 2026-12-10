import Foundation

struct AppSettings: Codable, Equatable {
    var outputDirectory: String
    var includeAppID: Bool
    var includeMinIOS: Bool
    var includeAccount: Bool

    static let `default` = AppSettings(
        outputDirectory: FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first?
            .appendingPathComponent("IPA Studio").path
            ?? NSHomeDirectory() + "/Downloads/IPA Studio",
        includeAppID: false,
        includeMinIOS: true,
        includeAccount: true
    )

    private static let storageKey = "ipa.settings"

    static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let value = try? JSONDecoder().decode(AppSettings.self, from: data) else {
            return .default
        }
        return value
    }

    func save() {
        guard let data = try? JSONEncoder().encode(self) else { return }
        UserDefaults.standard.set(data, forKey: Self.storageKey)
    }

    var outputDirectoryURL: URL {
        URL(fileURLWithPath: (outputDirectory as NSString).expandingTildeInPath)
    }
}
