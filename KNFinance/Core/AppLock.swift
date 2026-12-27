//
//  AppLock.swift
//  KNFinance
//
//  Created by Komron Nazarov on 19/12/26.
//

import Foundation
import LocalAuthentication
import Observation
import SwiftUI

/// Защита входа: PIN-код (PBKDF2 с солью в Keychain), Face ID / Touch ID и автоблокировка.
@MainActor @Observable final class AppLock {
  enum Outcome: Equatable {
    case unlocked
    case wrong(attemptsLeft: Int)
    case blocked(until: Date)
    /// Keychain не отдал запись: проверить PIN сейчас нельзя.
    case unavailable

    /// Текст для экрана ввода. `nil`, если PIN верный.
    var message: String? {
      switch self {
      case .unlocked: nil
      case .wrong(let left): "Неверный PIN-код. Осталось попыток: \(left)"
      case .blocked(let until):
        "Слишком много попыток. Повторите после " + until.formatted(date: .omitted, time: .shortened)
      case .unavailable: "Не удалось проверить PIN-код. Заблокируйте и разблокируйте iPhone, затем попробуйте снова."
      }
    }
  }

  /// Запрос PIN для подтверждения действия, когда биометрия выключена, недоступна или отменена.
  struct PINRequest: Identifiable {
    let id = UUID()
    let reason: String
    fileprivate let answer: CheckedContinuation<Bool, Never>
  }

  private struct Attempts: Codable {
    var failed = 0
    /// Сколько пауз подряд уже было: каждая следующая длиннее.
    var blocks = 0
    var blockedUntil: Date?
  }

  private enum Key {
    static let record = "pin.record"
    static let attempts = "pin.attempts"
    static let legacyHash = "pin.hash"
    static let legacySalt = "pin.salt"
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
  /// Паузы после пяти неверных попыток: минута, пять, пятнадцать, час.
  static let blockDurations: [TimeInterval] = [60, 300, 900, 3600]
  static let autoLockOptions = [0, 30, 60, 300]
  static let defaultAutoLock = 30

  private let store: SecretStore
  private let defaults: UserDefaults
  private var backgroundedAt: Date?

  private(set) var isEnabled: Bool
  private(set) var isLocked: Bool
  /// Keychain не прочитан: неизвестно, есть ли PIN, поэтому приложение закрыто.
  private(set) var storageFailed = false
  private(set) var request: PINRequest?
  private var attempts = Attempts()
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
    // До чтения Keychain считаем, что защита включена: ошибка не должна открывать приложение.
    isEnabled = true
    isLocked = true
    biometricsEnabled = defaults.bool(forKey: "lock.biometrics")
    autoLockAfter = defaults.object(forKey: "lock.after") as? Int ?? Self.defaultAutoLock
    storageFailed = true
    retryStorage()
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

  private func loadRecord() throws -> PINRecord? {
    if let data = try store.data(for: Key.record) {
      return try JSONDecoder().decode(PINRecord.self, from: data)
    }
    guard let hash = try store.data(for: Key.legacyHash), let salt = try store.data(for: Key.legacySalt)
    else { return nil }
    return PINRecord(legacyHash: hash, salt: salt)
  }

  private func save(_ pin: String) throws {
    try store.set(JSONEncoder().encode(PINRecord(pin: pin)), for: Key.record)
    // Старые записи больше не нужны: при чтении у новой приоритет.
    try? store.remove(Key.legacyHash)
    try? store.remove(Key.legacySalt)
  }

  /// Включает или меняет PIN. `false`, если Keychain не принял запись: прежнее состояние сохраняется.
  @discardableResult
  func enable(pin: String, biometrics: Bool) -> Bool {
    do { try save(pin) } catch { return false }
    biometricsEnabled = biometrics
    resetAttempts()
    storageFailed = false
    isEnabled = true
    isLocked = false
    return true
  }

  func disable() {
    for key in [Key.record, Key.legacyHash, Key.legacySalt] { try? store.remove(key) }
    biometricsEnabled = false
    resetAttempts()
    storageFailed = false
    isEnabled = false
    isLocked = false
  }

  /// Начальное состояние после удаления данных.
  func reset() {
    disable()
    autoLockAfter = Self.defaultAutoLock
  }

  func verify(_ pin: String, now: Date = .now) -> Outcome {
    if let until = attempts.blockedUntil, until > now { return .blocked(until: until) }
    let record: PINRecord
    do {
      guard let stored = try loadRecord() else { return .unavailable }
      record = stored
    } catch { return .unavailable }
    if record.matches(pin) {
      if record.rounds != PINRecord.rounds { try? save(pin) }
      resetAttempts()
      storageFailed = false
      isLocked = false
      return .unlocked
    }
    attempts.failed += 1
    guard attempts.failed >= Self.maxAttempts else {
      saveAttempts()
      return .wrong(attemptsLeft: Self.maxAttempts - attempts.failed)
    }
    let pause = Self.blockDurations[min(attempts.blocks, Self.blockDurations.count - 1)]
    let until = now.addingTimeInterval(pause)
    attempts = Attempts(failed: 0, blocks: attempts.blocks + 1, blockedUntil: until)
    saveAttempts()
    return .blocked(until: until)
  }

  private func saveAttempts() {
    if let data = try? JSONEncoder().encode(attempts) { try? store.set(data, for: Key.attempts) }
  }

  private func resetAttempts() {
    attempts = Attempts()
    try? store.remove(Key.attempts)
  }

  /// Keychain недоступен, пока iPhone заблокирован. Когда доступ появился, проверяем, есть ли PIN.
  private func retryStorage() {
    guard storageFailed else { return }
    do {
      let hasPIN = try loadRecord() != nil
      loadAttempts()
      storageFailed = false
      isEnabled = hasPIN
      if !hasPIN { isLocked = false }
    } catch {}
  }

  private func loadAttempts() {
    guard let data = try? store.data(for: Key.attempts),
      let saved = try? JSONDecoder().decode(Attempts.self, from: data)
    else { return }
    attempts = saved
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
    guard isEnabled else { return true }
    if canUseBiometrics, await authenticate(reason: reason) { return true }
    guard !isLocked else { return false }
    finishRequest(false)
    return await withCheckedContinuation { request = PINRequest(reason: reason, answer: $0) }
  }

  /// Закрывает запрос PIN: подтверждено или отменено.
  func finishRequest(_ confirmed: Bool) {
    guard let current = request else { return }
    request = nil
    current.answer.resume(returning: confirmed)
  }

  // MARK: Автоблокировка

  func lock() {
    guard isEnabled else { return }
    finishRequest(false)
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
    retryStorage()
    if let backgroundedAt, now.timeIntervalSince(backgroundedAt) >= TimeInterval(autoLockAfter) {
      lock()
    }
    backgroundedAt = nil
  }
}
