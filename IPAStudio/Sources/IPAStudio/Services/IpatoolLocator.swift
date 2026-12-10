import Foundation

/// 定位随应用打包的 ipatool 下载引擎。
///
/// 引擎只从应用包内 Resources 读取；开发调试时可通过环境变量
/// `IPATOOL_PATH` 指向外部二进制（例如仓库里的 `MainApp/macOS_arm64/...`）。
enum IpatoolLocator {
    static let resourceName = "ipatool-cpp-arm64"
    static let environmentKey = "IPATOOL_PATH"

    static func url() -> URL? {
        if let override = ProcessInfo.processInfo.environment[environmentKey],
           !override.isEmpty {
            let url = URL(fileURLWithPath: (override as NSString).expandingTildeInPath)
            return FileManager.default.isExecutableFile(atPath: url.path) ? url : nil
        }
        guard let bundled = Bundle.main.url(forResource: resourceName, withExtension: nil),
              FileManager.default.isExecutableFile(atPath: bundled.path) else {
            return nil
        }
        return bundled
    }
}
