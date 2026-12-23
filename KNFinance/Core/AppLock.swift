//
//  AppLock.swift
//  KNFinance
//
//  Created by Komron Nazarov on 19/12/26.
//

import CryptoKit
import Foundation
import LocalAuthentication
import Observation
import Security
import SwiftUI

/// Хранилище секретов. В приложении — Keychain, в тестах — память.
protocol SecretStore: AnyObject {
  func data(for key: String) -> Data?
  func set(_ data: Data, for key: String)
  func remove(_ key: String)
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

  func data(for key: String) -> Data? {
    var request = query(key)
    request[kSecReturnData as String] = true
    request[kSecMatchLimit as String] = kSecMatchLimitOne
    var result: AnyObject?
    guard SecItemCopyMatching(request as CFDictionary, &result) == errSecSuccess else { return nil }
    return result as? Data
  }

  func set(_ data: Data, for key: String) {
    let attributes: [String: Any] = [
      kSecValueData as String: data,
      kSecAttrAccessible as String: kSecAttrAccessibleWhenUnlockedThisDeviceOnly,
    ]
    let status = SecItemUpdate(query(key) as CFDictionary, attributes as CFDictionary)
    if status == errSecItemNotFound {
      SecItemAdd(query(key).merging(attributes) { $1 } as CFDictionary, nil)
    }
  }

  func remove(_ key: String) {
    SecItemDelete(query(key) as CFDictionary)
  }
}

final class MemoryStore: SecretStore {
  private var values: [String: Data] = [:]
  func data(for key: String) -> Data? { values[key] }
  func set(_ data: Data, for key: String) { values[key] = data }
  func remove(_ key: String) { values[key] = nil }
}

/// Защита входа: PIN-код (солёный SHA-256 в Keychain), Face ID / Touch ID и автоблокировка.
@MainActor @Observable final class AppLock {
  enum Outcome: Equatable {
    case unlocked
    case wrong(attemptsLeft: Int)
    case blocked(until: Date)
  }

  enum Biometry {
    case none, faceID, touchID, opticID
    var title: String {
      switch self {
      case .none: "Биометрия"
      case .faceID: "Face ID"
      case .touchID: "Touch ID"
      case .opticID: "Optic ID"
      }
    }
    var symbol: String {
      switch self {
      case .none: "lock"
      case .faceID: "faceid"
      case .touchID: "touchid"
      case .opticID: "opticid"
      }
    }
  }

  static let maxAttempts = 5
  static let blockDuration: TimeInterval = 60
  static let autoLockOptions = [0, 30, 60, 300]

  private let store: SecretStore
  private let defaults: UserDefaults
  private var backgroundedAt: Date?

  private(set) var isEnabled: Bool
  private(set) var isLocked: Bool
  private(set) var failedAttempts: Int
  private(set) var blockedUntil: Date?
  var biometricsEnabled: Bool {
    didSet { defaults.set(biometricsEnabled, forKey: "lock.biometrics") }
  }
  /// Через сколько секунд в фоне приложение блокируется.
  var autoLockAfter: Int {
    didSet { defaults.set(autoLockAfter, forKey: "lock.after") }
  }

  init(defaults: UserDefaults, store: SecretStore) {
    self.defaults = defaults
    self.store = store
    let enabled = store.data(for: "pin.hash") != nil
    isEnabled = enabled
    isLocked = enabled
    failedAttempts = defaults.integer(forKey: "lock.failed")
    blockedUntil = defaults.object(forKey: "lock.blockedUntil") as? Date
    biometricsEnabled = defaults.bool(forKey: "lock.biometrics")
    autoLockAfter = defaults.object(forKey: "lock.after") as? Int ?? 30
  }

  var biometry: Biometry {
    let context = LAContext()
    guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else {
      return .none
    }
    switch context.biometryType {
    case .faceID: return .faceID
    case .touchID: return .touchID
    case .opticID: return .opticID
    default: return .none
    }
  }

  var canUseBiometrics: Bool { isEnabled && biometricsEnabled && biometry != .none }

  // MARK: PIN

  /// PIN из 4 цифр без повторов и последовательностей (1111, 1234, 9876).
  nonisolated static func isAcceptable(_ pin: String) -> Bool {
    let digits = pin.compactMap(\.wholeNumberValue)
    guard digits.count == 4, pin.count == 4, Set(digits).count > 1 else { return false }
    let steps = zip(digits, digits.dropFirst()).map { $1 - $0 }
    return !(steps.allSatisfy { $0 == 1 } || steps.allSatisfy { $0 == -1 })
  }

  nonisolated private static func hash(_ pin: String, salt: Data) -> Data {
    Data(SHA256.hash(data: salt + Data(pin.utf8)))
  }

  func enable(pin: String, biometrics: Bool) {
    var salt = Data(count: 16)
    for index in salt.indices { salt[index] = .random(in: .min ... .max) }
    store.set(salt, for: "pin.salt")
    store.set(Self.hash(pin, salt: salt), for: "pin.hash")
    biometricsEnabled = biometrics
    resetAttempts()
    isEnabled = true
    isLocked = false
  }

  func disable() {
    store.remove("pin.hash")
    store.remove("pin.salt")
    biometricsEnabled = false
    resetAttempts()
    isEnabled = false
    isLocked = false
  }

  func verify(_ pin: String, now: Date = .now) -> Outcome {
    if let blockedUntil, blockedUntil > now { return .blocked(until: blockedUntil) }
    guard let salt = store.data(for: "pin.salt"), let stored = store.data(for: "pin.hash") else {
      return .wrong(attemptsLeft: 0)
    }
    if Self.hash(pin, salt: salt) == stored {
      resetAttempts()
      isLocked = false
      return .unlocked
    }
    failedAttempts += 1
    defaults.set(failedAttempts, forKey: "lock.failed")
    if failedAttempts >= Self.maxAttempts {
      let until = now.addingTimeInterval(Self.blockDuration)
      blockedUntil = until
      failedAttempts = 0
      defaults.set(0, forKey: "lock.failed")
      defaults.set(until, forKey: "lock.blockedUntil")
      return .blocked(until: until)
    }
    return .wrong(attemptsLeft: Self.maxAttempts - failedAttempts)
  }

  private func resetAttempts() {
    failedAttempts = 0
    blockedUntil = nil
    defaults.removeObject(forKey: "lock.failed")
    defaults.removeObject(forKey: "lock.blockedUntil")
  }

  // MARK: Биометрия

  /// Запрашивает Face ID / Touch ID. Возвращает `true`, если владелец подтверждён.
  func authenticate(reason: String) async -> Bool {
    let context = LAContext()
    context.localizedCancelTitle = "Ввести PIN"
    guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else {
      return false
    }
    return await withCheckedContinuation { continuation in
      context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) {
        @Sendable success, _ in continuation.resume(returning: success)
      }
    }
  }

  /// Можно ли подтвердить владельца средствами iPhone: биометрией или код-паролем.
  var canVerifyOwner: Bool { LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) }

  /// Подтверждение владельца устройства: Face ID / Touch ID, а при неудаче код-пароль iPhone.
  func authenticateOwner(reason: String) async -> Bool {
    let context = LAContext()
    guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else { return false }
    return await withCheckedContinuation { continuation in
      context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) {
        @Sendable success, _ in continuation.resume(returning: success)
      }
    }
  }

  func unlockWithBiometrics() async {
    guard canUseBiometrics, isLocked else { return }
    if await authenticate(reason: "Вход в KNFinance") {
      resetAttempts()
      isLocked = false
    }
  }

  /// Подтверждение чувствительного действия (например, показа реквизитов карты).
  func confirm(reason: String) async -> Bool {
    guard isEnabled, biometricsEnabled, biometry != .none else { return true }
    return await authenticate(reason: reason)
  }

  // MARK: Автоблокировка

  func lock() {
    guard isEnabled else { return }
    isLocked = true
  }

  func scenePhaseChanged(to phase: ScenePhase, now: Date = .now) {
    switch phase {
    case .background: didEnterBackground(now: now)
    case .active: didBecomeActive(now: now)
    default: break
    }
  }

  func didEnterBackground(now: Date = .now) {
    backgroundedAt = now
    if autoLockAfter == 0 { lock() }
  }

  func didBecomeActive(now: Date = .now) {
    if let backgroundedAt, now.timeIntervalSince(backgroundedAt) >= TimeInterval(autoLockAfter) {
      lock()
    }
    backgroundedAt = nil
  }
}
