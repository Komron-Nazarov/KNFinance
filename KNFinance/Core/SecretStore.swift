//
//  SecretStore.swift
//  KNFinance
//
//  Хранилище секретов. В приложении это Keychain, в тестах память.
//

import Foundation
import Security

/// «Записи нет» и «не удалось прочитать» различаются: во втором случае приложение остаётся закрытым.
protocol SecretStore: AnyObject {
  func data(for key: String) throws -> Data?
  func set(_ data: Data, for key: String) throws
  func remove(_ key: String) throws
}

nonisolated struct SecretStoreError: Error, Equatable {
  let status: OSStatus
}

/// Keychain: данные доступны только на этом устройстве и только после разблокировки iPhone.
final class KeychainStore: SecretStore {
  private let service: String
  init(service: String) { self.service = service }

  private func query(_ key: String) -> [String: Any] {
    [
      kSecClass as String: kSecClassGenericPassword,
      kSecAttrService as String: service,
      kSecAttrAccount as String: key,
    ]
  }

  func data(for key: String) throws -> Data? {
    var request = query(key)
    request[kSecReturnData as String] = true
    request[kSecMatchLimit as String] = kSecMatchLimitOne
    var result: AnyObject?
    let status = SecItemCopyMatching(request as CFDictionary, &result)
    if status == errSecItemNotFound { return nil }
    guard status == errSecSuccess, let data = result as? Data else {
      throw SecretStoreError(status: status)
    }
    return data
  }

  func set(_ data: Data, for key: String) throws {
    let attributes: [String: Any] = [
      kSecValueData as String: data,
      kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
    ]
    var status = SecItemUpdate(query(key) as CFDictionary, attributes as CFDictionary)
    if status == errSecItemNotFound {
      status = SecItemAdd(query(key).merging(attributes) { $1 } as CFDictionary, nil)
    }
    guard status == errSecSuccess else { throw SecretStoreError(status: status) }
  }

  func remove(_ key: String) throws {
    let status = SecItemDelete(query(key) as CFDictionary)
    guard status == errSecSuccess || status == errSecItemNotFound else {
      throw SecretStoreError(status: status)
    }
  }
}

final class MemoryStore: SecretStore {
  private var values: [String: Data] = [:]
  func data(for key: String) -> Data? { values[key] }
  func set(_ data: Data, for key: String) { values[key] = data }
  func remove(_ key: String) { values[key] = nil }
}
