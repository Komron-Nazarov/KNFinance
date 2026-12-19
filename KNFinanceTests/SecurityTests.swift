//
//  SecurityTests.swift
//  KNFinanceTests
//

import Foundation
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
    let hash = store.data(for: "pin.hash")
    #expect(hash?.count == 32)
    #expect(hash != Data("2580".utf8))
    #expect(store.data(for: "pin.salt")?.count == 16)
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
    let until = now.addingTimeInterval(AppLock.blockDuration)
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
    #expect(store.data(for: "pin.hash") == nil && store.data(for: "pin.salt") == nil)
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
}
