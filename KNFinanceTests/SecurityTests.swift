import Foundation
import Testing
@testable import KNFinance

@MainActor
@Suite("PIN-код и сессия")
struct SecurityTests {
    private func makeDefaults() -> UserDefaults {
        let name = "tests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func pinIsStoredAsSaltedHash() {
        let storage = InMemorySecureStorage()
        let service = PINService(storage: storage)
        #expect(!service.isPINSet)
        service.setPIN("2580")
        #expect(service.isPINSet)
        let stored = storage.data(for: "pin.hash")
        #expect(stored != nil)
        #expect(stored != Data("2580".utf8))
        #expect(stored?.count == 32)
    }

    @Test func pinVerificationAndAttempts() {
        let service = PINService(storage: InMemorySecureStorage())
        service.setPIN("2580")
        #expect(service.verify("2580") == .success)
        #expect(service.verify("0000") == .failure(attemptsLeft: 4))
        #expect(service.verify("0000") == .failure(attemptsLeft: 3))
        #expect(service.verify("2580") == .success)
        #expect(service.attemptsLeft == PINService.maxAttempts)
    }

    @Test func lockOutAfterMaxAttempts() {
        let service = PINService(storage: InMemorySecureStorage())
        service.setPIN("2580")
        for _ in 0..<(PINService.maxAttempts - 1) {
            _ = service.verify("1111")
        }
        #expect(service.verify("1111") == .lockedOut)
        #expect(service.verify("2580") == .lockedOut)
    }

    @Test func sessionFlow() {
        let settings = AppSettings(defaults: makeDefaults())
        let pins = PINService(storage: InMemorySecureStorage())
        let session = SessionManager(settings: settings, pinService: pins, biometrics: BiometricService())
        #expect(session.phase == .onboarding)

        session.completeOnboarding()
        #expect(session.phase == .signIn)

        session.didVerifyPhone()
        #expect(session.phase == .createPIN)

        session.createPIN("2580", enableBiometrics: false)
        #expect(session.phase == .unlocked)

        session.lock()
        #expect(session.phase == .locked)

        #expect(session.unlock(with: "0000") == .failure(attemptsLeft: 4))
        #expect(session.phase == .locked)
        #expect(session.unlock(with: "2580") == .success)
        #expect(session.phase == .unlocked)
    }

    @Test func tooManyWrongPINsSignsOut() {
        let settings = AppSettings(defaults: makeDefaults())
        settings.hasCompletedOnboarding = true
        let pins = PINService(storage: InMemorySecureStorage())
        pins.setPIN("2580")
        let session = SessionManager(settings: settings, pinService: pins, biometrics: BiometricService())
        #expect(session.phase == .locked)
        for _ in 0..<PINService.maxAttempts {
            _ = session.unlock(with: "1111")
        }
        #expect(session.phase == .signIn)
        #expect(session.signInNotice != nil)
        #expect(!pins.isPINSet)
    }

    @Test func autoLockAfterBackgroundTimeout() {
        let settings = AppSettings(defaults: makeDefaults())
        settings.hasCompletedOnboarding = true
        settings.autoLock = .oneMinute
        let session = SessionManager(settings: settings, pinService: PINService(storage: InMemorySecureStorage()), biometrics: BiometricService())
        session.didVerifyPhone()
        session.createPIN("2580", enableBiometrics: false)

        let start = Date()
        session.didEnterBackground(at: start)
        session.didBecomeActive(at: start.addingTimeInterval(30))
        #expect(session.phase == .unlocked)

        session.didEnterBackground(at: start)
        session.didBecomeActive(at: start.addingTimeInterval(61))
        #expect(session.phase == .locked)
    }

    @Test func settingsPersist() {
        let defaults = makeDefaults()
        let settings = AppSettings(defaults: defaults)
        settings.hideBalances = true
        settings.appearance = .dark
        settings.autoLock = .fiveMinutes
        let restored = AppSettings(defaults: defaults)
        #expect(restored.hideBalances)
        #expect(restored.appearance == .dark)
        #expect(restored.autoLock == .fiveMinutes)
    }
}
