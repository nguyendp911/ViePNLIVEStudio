import Foundation
import Security

enum ConnectionVault {
    private static var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "vn.viepn.wallai.livestudio.connection.v1",
         kSecAttrAccount as String: "default-rtmp",
         kSecAttrSynchronizable as String: false]
    }
    enum VaultError: LocalizedError {
        case unavailable
        var errorDescription: String? { "Không thể truy cập Keychain. Hãy mở khóa thiết bị và kiểm tra lại quyền ký ứng dụng." }
    }
    static func save(_ fields: ConnectionFields) throws {
        let data = try JSONEncoder().encode(fields)
        let attrs: [String: Any] = [kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let status = SecItemUpdate(query as CFDictionary, attrs as CFDictionary)
        if status == errSecSuccess { return }
        guard status == errSecItemNotFound else { throw VaultError.unavailable }
        var item = query; attrs.forEach { item[$0.key] = $0.value }
        guard SecItemAdd(item as CFDictionary, nil) == errSecSuccess else { throw VaultError.unavailable }
    }
    static func load() throws -> ConnectionFields? {
        var q = query; q[kSecReturnData as String] = true; q[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(q as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data,
              let fields = try? JSONDecoder().decode(ConnectionFields.self, from: data) else { throw VaultError.unavailable }
        return fields
    }
    static func remove() throws {
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw VaultError.unavailable }
    }
}
