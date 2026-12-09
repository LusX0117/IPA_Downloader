import Foundation

struct DownloadTask: Identifiable, Equatable {
    enum Status: String {
        case queued
        case downloading
        case completed
        case failed
        case cancelled
    }

    let id: UUID
    let app: StoreApp
    let version: VersionOption?
    var status: Status = .queued
    var bytesWritten: Int64 = 0
    var totalBytes: Int64?
    var speed: Double = 0
    var message = ""
    var outputURL: URL?
    var createdAt = Date()
    var finishedAt: Date?

    init(app: StoreApp, version: VersionOption?) {
        self.id = UUID()
        self.app = app
        self.version = version
    }

    /// 参考大小来自 App Store 的当前版本，历史版本可能不准，因此进度上限锁在 99%。
    var progress: Double {
        guard let totalBytes, totalBytes > 0 else { return 0 }
        return min(Double(bytesWritten) / Double(totalBytes), 0.99)
    }

    var isActive: Bool {
        status == .queued || status == .downloading
    }

    var progressDescription: String {
        let written = ByteFormat.fileSize(bytesWritten)
        guard let totalBytes, totalBytes > 0 else { return written }
        return "\(written) / \(ByteFormat.fileSize(totalBytes)) · \(Int(progress * 100))%"
    }

    var speedDescription: String {
        ByteFormat.speed(speed)
    }

    var versionLabel: String {
        version?.displayVersion ?? app.resolvedVersionLabel
    }
}
