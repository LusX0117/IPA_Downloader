import Foundation

enum ByteFormat {
    static func fileSize(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }

    static func speed(_ bytesPerSecond: Double) -> String {
        guard bytesPerSecond > 0 else { return "" }
        return fileSize(Int64(bytesPerSecond)) + "/s"
    }
}

enum DateFormat {
    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    private static let mediumFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    static func time(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    static func medium(_ date: Date?) -> String {
        guard let date else { return "—" }
        return mediumFormatter.string(from: date)
    }
}

enum FileNameSanitizer {
    private static let invalidCharacters = CharacterSet(charactersIn: "\\/:*?\"<>|")

    static func sanitize(_ value: String) -> String {
        value.components(separatedBy: invalidCharacters)
            .joined(separator: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
