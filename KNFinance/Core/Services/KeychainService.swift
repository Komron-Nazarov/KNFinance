import Foundation
import Security

/// Хранилище секретов в Keychain. Данные доступны только на этом устройстве и только после разблокировки.
protocol SecureStorage: AnyObject {
    func data(for key: String) -> Data?
    @discardableResult func set(_ data: Data, for key: String) -> Bool
    @discardableResult func remove(_ key: String) -> Bool
}

final class KeychainService: SecureStorage {
    private let service: String

    init(service: String = Bundle.main.bundleIdentifier ?? "com.komronnazarov.KNFinance") {
        self.service = service
    }

    private func baseQuery(for key: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key,
        ]
    }

    func data(for key: String) -> Data? {
        var query = baseQuery(for: key)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else { return nil }
        return result as? Data
    }

    @discardableResult
    func set(_ data: Data, for key: String) -> Bool {
        let query = baseQuery(for: key)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
        ]
        let updateStatus = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if updateStatus == errSecSuccess { return true }
        guard updateStatus == errSecItemNotFound else { return false }
        let addQuery = query.merging(attributes) { _, new in new }
        return SecItemAdd(addQuery as CFDictionary, nil) == errSecSuccess
    }

    @discardableResult
    func remove(_ key: String) -> Bool {
        let status = SecItemDelete(baseQuery(for: key) as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

/// Хранилище в памяти — для тестов и превью.
final class InMemorySecureStorage: SecureStorage {
    private var storage: [String: Data] = [:]

    init() {}

    func data(for key: String) -> Data? { storage[key] }

    @discardableResult
    func set(_ data: Data, for key: String) -> Bool {
        storage[key] = data
        return true
    }

    @discardableResult
    func remove(_ key: String) -> Bool {
        storage[key] = nil
        return true
    }
}
