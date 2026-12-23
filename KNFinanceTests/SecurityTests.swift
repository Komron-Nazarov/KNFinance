//
//  SecurityTests.swift
//  KNFinanceTests
//

import CryptoKit
import Foundation
import Security
import Testing

@testable import KNFinance

@MainActor struct SecurityTests {
  private func makeLock(store: MemoryStore? = nil) -> (AppLock, UserDefaults) {
    let name = "security-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return (AppLock(defaults: defaults, store: store ?? MemoryStore()), defaults)
  }

  @Test(arguments: ["1111", "1234", "9876", "12", "12a4", "12345", ""])
  func weakPINsAreRejected(_ pin: String) {
    #expect(!AppLock.isAcceptable(pin))
  }

  @Test(arguments: ["2580", "1357", "0491", "1122"])
  func reasonablePINsAreAccepted(_ pin: String) {
    #expect(AppLock.isAcceptable(pin))
  }

  @Test func enableStoresOnlySaltedHash() {
    let store = MemoryStore()
    let (lock, _) = makeLock(store: store)
    #expect(!lock.isEnabled && !lock.isLocked)
    lock.enable(pin: "2580", biometrics: false)
    #expect(lock.isEnabled && !lock.isLocked)
    let record = store.data(for: "pin.record").flatMap { try? JSONDecoder().decode(PINRecord.self, from: $0) }
    #expect(record?.hash.count == 32 && record?.salt.count == 16)
    #expect(record?.rounds == PINRecord.rounds)
    #expect(record?.matches("2580") == true && record?.matches("2581") == false)
  }

  @Test func relaunchStartsLockedAndCorrectPINUnlocks() {
    let store = MemoryStore()
    let (first, defaults) = makeLock(store: store)
    first.enable(pin: "2580", biometrics: false)
    let relaunched = AppLock(defaults: defaults, store: store)
    #expect(relaunched.isLocked)
    #expect(relaunched.verify("2580") == .unlocked)
    #expect(!relaunched.isLocked)
  }

  @Test func fiveWrongAttemptsBlockForAMinute() {
    let (lock, _) = makeLock()
    lock.enable(pin: "2580", biometrics: false)
    lock.lock()
    let now = Date(timeIntervalSince1970: 1_000_000)
    for left in (1...4).reversed() {
      #expect(lock.verify("0000", now: now) == .wrong(attemptsLeft: left))
    }
    let until = now.addingTimeInterval(AppLock.blockDurations[0])
    #expect(lock.verify("0000", now: now) == .blocked(until: until))
    // Даже верный PIN не принимается до конца блокировки.
    #expect(lock.verify("2580", now: now.addingTimeInterval(30)) == .blocked(until: until))
    #expect(lock.isLocked)
    #expect(lock.verify("2580", now: until.addingTimeInterval(1)) == .unlocked)
  }

  @Test func disableRemovesSecrets() {
    let store = MemoryStore()
    let (lock, _) = makeLock(store: store)
    lock.enable(pin: "2580", biometrics: true)
    lock.disable()
    #expect(!lock.isEnabled && !lock.biometricsEnabled)
    #expect(store.data(for: "pin.record") == nil && store.data(for: "pin.attempts") == nil)
    lock.lock()
    #expect(!lock.isLocked)
  }

  @Test func autoLockRespectsTimeout() {
    let (lock, _) = makeLock()
    lock.enable(pin: "2580", biometrics: false)
    lock.autoLockAfter = 60
    let start = Date(timeIntervalSince1970: 0)
    lock.didEnterBackground(now: start)
    lock.didBecomeActive(now: start.addingTimeInterval(20))
    #expect(!lock.isLocked)
    lock.didEnterBackground(now: start.addingTimeInterval(30))
    lock.didBecomeActive(now: start.addingTimeInterval(95))
    #expect(lock.isLocked)
  }

  @Test func immediateAutoLock() {
    let (lock, _) = makeLock()
    lock.enable(pin: "2580", biometrics: false)
    lock.autoLockAfter = 0
    lock.didEnterBackground()
    #expect(lock.isLocked)
  }

  @Test func legacyPINUnlocksAndIsUpgraded() {
    let store = MemoryStore()
    let salt = Data(repeating: 7, count: 16)
    store.set(salt, for: "pin.salt")
    store.set(Data(SHA256.hash(data: salt + Data("2580".utf8))), for: "pin.hash")
    let (lock, _) = makeLock(store: store)
    #expect(lock.isLocked)
    #expect(lock.verify("2580") == .unlocked)
    #expect(store.data(for: "pin.hash") == nil && store.data(for: "pin.record") != nil)
    lock.lock()
    #expect(lock.verify("2580") == .unlocked)
  }

  @Test func pausesGrowAndSurviveRelaunch() {
    let store = MemoryStore()
    let (lock, defaults) = makeLock(store: store)
    lock.enable(pin: "2580", biometrics: false)
    var now = Date(timeIntervalSince1970: 1_000_000)
    for pause in AppLock.blockDurations.prefix(2) {
      for _ in 1..<AppLock.maxAttempts { _ = lock.verify("0000", now: now) }
      let until = now.addingTimeInterval(pause)
      #expect(lock.verify("0000", now: now) == .blocked(until: until))
      #expect(AppLock(defaults: defaults, store: store).verify("2580", now: now) == .blocked(until: until))
      now = until.addingTimeInterval(1)
    }
  }

  @Test func unreadableKeychainKeepsAppLocked() {
    let store = BrokenStore()
    let defaults = UserDefaults(suiteName: "security-\(UUID().uuidString)")!
    let lock = AppLock(defaults: defaults, store: store)
    #expect(lock.isLocked && lock.storageFailed)
    #expect(lock.verify("2580") == .unavailable)
    #expect(!lock.enable(pin: "2580", biometrics: false))
    // Доступ вернулся, PIN не задан: приложение открывается.
    store.broken = false
    lock.didBecomeActive()
    #expect(!lock.isLocked && !lock.isEnabled)
  }

  @Test func actionWithoutBiometricsAsksForPIN() async {
    let (lock, _) = makeLock()
    #expect(await lock.confirm(reason: "Оплата"))
    lock.enable(pin: "2580", biometrics: false)
    for answer in [true, false] {
      let result = Task { await lock.confirm(reason: "Оплата") }
      while lock.request == nil { await Task.yield() }
      #expect(lock.request?.reason == "Оплата")
      lock.finishRequest(answer)
      #expect(await result.value == answer)
    }
  }
}

@MainActor private final class BrokenStore: SecretStore {
  var broken = true
  private let memory = MemoryStore()
  private func check() throws { if broken { throw SecretStoreError(status: errSecInteractionNotAllowed) } }
  func data(for key: String) throws -> Data? { try check(); return memory.data(for: key) }
  func set(_ data: Data, for key: String) throws { try check(); memory.set(data, for: key) }
  func remove(_ key: String) throws { try check(); memory.remove(key) }
}
