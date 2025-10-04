import Foundation
import Security

class KeychainManager {
    static let shared = KeychainManager()

    private init() {}

    private enum Keys {
        static let accessToken = "mtb_access_token"
        static let refreshToken = "mtb_refresh_token"
    }

    // MARK: - Public Methods

    func saveAccessToken(_ token: String) {
        save(key: Keys.accessToken, value: token)
    }

    func saveRefreshToken(_ token: String) {
        save(key: Keys.refreshToken, value: token)
    }

    func getAccessToken() -> String? {
        let token = getValue(for: Keys.accessToken)
        if token != nil {
            print("✅ KeychainManager: Access token found in Keychain")
        } else {
            print("ℹ️ KeychainManager: No access token in Keychain")
        }
        return token
    }

    func getRefreshToken() -> String? {
        let token = getValue(for: Keys.refreshToken)
        if token != nil {
            print("✅ KeychainManager: Refresh token found in Keychain")
        } else {
            print("ℹ️ KeychainManager: No refresh token in Keychain")
        }
        return token
    }

    func clearAccessToken() {
        delete(key: Keys.accessToken)
    }

    func clearRefreshToken() {
        delete(key: Keys.refreshToken)
    }

    func clearAllTokens() {
        clearAccessToken()
        clearRefreshToken()
    }

    // MARK: - Private Methods

    private func save(key: String, value: String) {
        guard let data = value.data(using: .utf8) else {
            print("❌ KeychainManager: Failed to convert string to data")
            return
        }

        // Delete existing item first
        delete(key: key)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        if status == errSecSuccess {
            print("✅ KeychainManager: Successfully saved \(key)")
        } else {
            print("❌ KeychainManager: Failed to save \(key), status: \(status)")
        }
    }

    private func getValue(for key: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecSuccess,
           let data = result as? Data,
           let value = String(data: data, encoding: .utf8) {
            print("✅ KeychainManager: Successfully retrieved \(key)")
            return value
        } else if status == errSecItemNotFound {
            print("ℹ️ KeychainManager: No value found for \(key)")
            return nil
        } else {
            print("❌ KeychainManager: Failed to retrieve \(key), status: \(status)")
            return nil
        }
    }

    private func delete(key: String) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: key
        ]

        let status = SecItemDelete(query as CFDictionary)

        if status == errSecSuccess || status == errSecItemNotFound {
            print("✅ KeychainManager: Successfully deleted \(key)")
        } else {
            print("❌ KeychainManager: Failed to delete \(key), status: \(status)")
        }
    }
}