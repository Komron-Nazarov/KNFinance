import Foundation
import Observation

/// Контейнер зависимостей приложения (composition root).
@Observable
final class AppDependencies {
    let settings: AppSettings
    let session: SessionManager
    let store: BankStore
    let router: AppRouter

    init(settings: AppSettings, session: SessionManager, store: BankStore, router: AppRouter) {
        self.settings = settings
        self.session = session
        self.store = store
        self.router = router
    }

    static func live() -> AppDependencies {
        let arguments = ProcessInfo.processInfo.arguments
        // Для UI-тестов: чистое состояние и мгновенные ответы «сервера».
        let isUITesting = arguments.contains("-ui-testing")
        let defaults: UserDefaults
        let storage: SecureStorage
        if isUITesting {
            let suiteName = "ui-tests"
            UserDefaults().removePersistentDomain(forName: suiteName)
            defaults = UserDefaults(suiteName: suiteName) ?? .standard
            storage = InMemorySecureStorage()
        } else {
            defaults = .standard
            storage = KeychainService()
        }
        let settings = AppSettings(defaults: defaults)
        let session = SessionManager(settings: settings, pinService: PINService(storage: storage), biometrics: BiometricService())
        let service = MockBankService(latency: isUITesting ? .zero : .milliseconds(600))
        return AppDependencies(settings: settings, session: session, store: BankStore(service: service), router: AppRouter())
    }

    /// Зависимости для SwiftUI-превью: пользователь уже вошёл, данные загружены.
    static func preview() -> AppDependencies {
        let settings = AppSettings(defaults: UserDefaults(suiteName: "preview") ?? .standard)
        let session = SessionManager(settings: settings, pinService: PINService(storage: InMemorySecureStorage()), biometrics: BiometricService())
        let store = BankStore(service: MockBankService(latency: .zero))
        store.apply(MockData.snapshot())
        return AppDependencies(settings: settings, session: session, store: store, router: AppRouter())
    }
}
