import Foundation
import Security

enum KeychainStore {
    private static let service = "com.local.ipadownloader.mac"
    private static let account = "keychainPassphrase"

    private static func query() -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }

    static func save(_ value: String) {
        guard !value.isEmpty else { return }
        let data = Data(value.utf8)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]
        let addResult = SecItemAdd(query().merging(attributes) { _, new in new } as CFDictionary, nil)
        if addResult == errSecDuplicateItem {
            SecItemUpdate(query() as CFDictionary, attributes as CFDictionary)
        }
    }

    static func load() -> String? {
        var item: CFTypeRef?
        var getQuery = query()
        getQuery[kSecReturnData as String] = true
        getQuery[kSecMatchLimit as String] = kSecMatchLimitOne
        guard SecItemCopyMatching(getQuery as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func delete() {
        SecItemDelete(query() as CFDictionary)
    }
}
