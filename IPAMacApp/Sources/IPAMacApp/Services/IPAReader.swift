import Foundation

enum IPAReader {
    struct Metadata {
        let minOS: String
        let platform: String
    }

    static func metadata(at url: URL) -> Metadata? {
        let listing = run("/usr/bin/unzip", ["-Z1", url.path])
        let entries = listing.split(separator: "\n").map(String.init)
        guard let infoEntry = entries.first(where: { entry in
            guard entry.hasPrefix("Payload/"), entry.hasSuffix(".app/Info.plist") else { return false }
            let remainder = entry.dropFirst("Payload/".count)
            return !remainder.contains("/")
        }) else { return nil }

        let data = runData("/usr/bin/unzip", ["-p", url.path, infoEntry])
        guard !data.isEmpty,
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else {
            return nil
        }

        let minOS = plist["MinimumOSVersion"] as? String ?? "NA"
        var platform = "iOS"
        if let name = plist["DTPlatformName"] as? String {
            platform = platformName(name)
        } else if let names = plist["CFBundleSupportedPlatforms"] as? [String], let first = names.first {
            platform = platformName(first)
        }
        return Metadata(minOS: minOS, platform: platform)
    }

    private static func platformName(_ raw: String) -> String {
        let value = raw.lowercased()
        if value.contains("iphoneos") { return "iOS" }
        if value.contains("ipados") { return "iPadOS" }
        if value.contains("tvos") { return "tvOS" }
        if value.contains("watchos") { return "watchOS" }
        return raw
    }

    private static func run(_ path: String, _ arguments: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }

    private static func runData(_ path: String, _ arguments: [String]) -> Data {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()
        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return data
        } catch {
            return Data()
        }
    }
}
