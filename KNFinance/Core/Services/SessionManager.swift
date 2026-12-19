import Foundation
import Observation

/// Управляет жизненным циклом сессии: онбординг → вход по SMS → создание PIN → блокировка/разблокировка.
@Observable
final class SessionManager {
    enum Phase: Equatable {
        case onboarding
        case signIn
        case createPIN
        case locked
        case unlocked
    }

    private(set) var phase: Phase
    /// Сообщение, показываемое на экране входа (например, после блокировки по попыткам).
    var signInNotice: String?

    @ObservationIgnored let pinService: PINService
    @ObservationIgnored let biometrics: BiometricService
    @ObservationIgnored private let settings: AppSettings
    @ObservationIgnored private var backgroundedAt: Date?

    init(settings: AppSettings, pinService: PINService, biometrics: BiometricService) {
        self.settings = settings
        self.pinService = pinService
        self.biometrics = biometrics
        if !settings.hasCompletedOnboarding {
            phase = .onboarding
        } else if pinService.isPINSet {
            phase = .locked
        } else {
            phase = .signIn
        }
    }

    var canUseBiometrics: Bool { settings.biometricsEnabled && biometrics.isAvailable }

    func completeOnboarding() {
        settings.hasCompletedOnboarding = true
        phase = pinService.isPINSet ? .locked : .signIn
    }

    /// Вызывается после успешной проверки SMS-кода.
    func didVerifyPhone() {
        signInNotice = nil
        phase = .createPIN
    }

    func createPIN(_ pin: String, enableBiometrics: Bool) {
        pinService.setPIN(pin)
        settings.biometricsEnabled = enableBiometrics
        phase = .unlocked
    }

    /// Проверяет PIN. При исчерпании попыток выполняет выход.
    func unlock(with pin: String) -> PINService.VerificationResult {
        let result = pinService.verify(pin)
        switch result {
        case .success:
            phase = .unlocked
        case .lockedOut:
            signOut(notice: "Превышено число попыток ввода PIN. Войдите заново по номеру телефона.")
        case .failure:
            break
        }
        return result
    }

    func unlockWithBiometrics() async -> Bool {
        guard canUseBiometrics else { return false }
        let success = await biometrics.authenticate(reason: "Вход в KN Finance")
        if success { phase = .unlocked }
        return success
    }

    func lock() {
        guard phase == .unlocked else { return }
        phase = .locked
    }

    func signOut(notice: String? = nil) {
        pinService.reset()
        settings.resetForSignOut()
        signInNotice = notice
        phase = .signIn
    }

    // MARK: - Автоблокировка

    func didEnterBackground(at date: Date = .now) {
        backgroundedAt = date
    }

    func didBecomeActive(at date: Date = .now) {
        defer { backgroundedAt = nil }
        guard phase == .unlocked, let backgroundedAt else { return }
        if date.timeIntervalSince(backgroundedAt) >= TimeInterval(settings.autoLock.rawValue) {
            lock()
        }
    }
}
