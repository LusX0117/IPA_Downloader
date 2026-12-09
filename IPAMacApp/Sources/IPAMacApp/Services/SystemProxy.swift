import Foundation
import SystemConfiguration

enum SystemProxy {
    static func url() -> URL? {
        guard let raw = SCDynamicStoreCopyProxies(nil) else { return nil }
        let settings = raw as! [String: Any]

        let httpsEnable = kSCPropNetProxiesHTTPSEnable as String
        let httpsProxy = kSCPropNetProxiesHTTPSProxy as String
        let httpsPort = kSCPropNetProxiesHTTPSPort as String
        let httpEnable = kSCPropNetProxiesHTTPEnable as String
        let httpProxy = kSCPropNetProxiesHTTPProxy as String
        let httpPort = kSCPropNetProxiesHTTPPort as String

        func makeURL(enableKey: String, hostKey: String, portKey: String) -> URL? {
            guard let number = settings[enableKey] as? NSNumber, number.boolValue,
                  let host = settings[hostKey] as? String, !host.isEmpty else { return nil }
            let port = (settings[portKey] as? NSNumber)?.intValue ?? 1080
            return URL(string: "http://\(host):\(port)")
        }

        return makeURL(enableKey: httpsEnable, hostKey: httpsProxy, portKey: httpsPort)
            ?? makeURL(enableKey: httpEnable, hostKey: httpProxy, portKey: httpPort)
    }

    static func environment() -> [String: String] {
        var env = ProcessInfo.processInfo.environment
        if let proxy = url() {
            env["https_proxy"] = proxy.absoluteString
            env["http_proxy"] = proxy.absoluteString
        }
        return env
    }
}
