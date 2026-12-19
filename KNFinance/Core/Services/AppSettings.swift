import Foundation
import Observation
import SwiftUI
import UIKit

/// Пользовательские настройки приложения, сохраняемые в `UserDefaults`.
@Observable
final class AppSettings {
    enum Appearance: String, CaseIterable, Identifiable {
        case system
        case light
        case dark

        var id: String { rawValue }

        var title: String {
            switch self {
            case .system: "Как в системе"
            case .light: "Светлая"
            case .dark: "Тёмная"
            }
        }

        var colorScheme: ColorScheme? {
            switch self {
            case .system: nil
            case .light: .light
            case .dark: .dark
            }
        }
    }

    enum AutoLock: Int, CaseIterable, Identifiable {
        case immediately = 0
        case oneMinute = 60
        case fiveMinutes = 300
        case fifteenMinutes = 900

        var id: Int { rawValue }

        var title: String {
            switch self {
            case .immediately: "Сразу"
            case .oneMinute: "Через 1 минуту"
            case .fiveMinutes: "Через 5 минут"
            case .fifteenMinutes: "Через 15 минут"
            }
        }
    }

    private enum Keys {
        static let hideBalances = "settings.hideBalances"
        static let biometricsEnabled = "settings.biometricsEnabled"
        static let appearance = "settings.appearance"
        static let autoLock = "settings.autoLock"
        static let pushEnabled = "settings.pushEnabled"
        static let operationAlerts = "settings.operationAlerts"
        static let hasCompletedOnboarding = "settings.hasCompletedOnboarding"
    }

    @ObservationIgnored private let defaults: UserDefaults

    var hideBalances: Bool { didSet { defaults.set(hideBalances, forKey: Keys.hideBalances) } }
    var biometricsEnabled: Bool { didSet { defaults.set(biometricsEnabled, forKey: Keys.biometricsEnabled) } }
    var appearance: Appearance { didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) } }
    var autoLock: AutoLock { didSet { defaults.set(autoLock.rawValue, forKey: Keys.autoLock) } }
    var pushEnabled: Bool { didSet { defaults.set(pushEnabled, forKey: Keys.pushEnabled) } }
    var operationAlerts: Bool { didSet { defaults.set(operationAlerts, forKey: Keys.operationAlerts) } }
    var hasCompletedOnboarding: Bool { didSet { defaults.set(hasCompletedOnboarding, forKey: Keys.hasCompletedOnboarding) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hideBalances = defaults.bool(forKey: Keys.hideBalances)
        biometricsEnabled = defaults.bool(forKey: Keys.biometricsEnabled)
        appearance = Appearance(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        autoLock = AutoLock(rawValue: defaults.object(forKey: Keys.autoLock) as? Int ?? AutoLock.oneMinute.rawValue) ?? .oneMinute
        pushEnabled = defaults.object(forKey: Keys.pushEnabled) as? Bool ?? true
        operationAlerts = defaults.object(forKey: Keys.operationAlerts) as? Bool ?? true
        hasCompletedOnboarding = defaults.bool(forKey: Keys.hasCompletedOnboarding)
    }

    /// Сбрасывает настройки при выходе из аккаунта (онбординг повторно не показываем).
    func resetForSignOut() {
        hideBalances = false
        biometricsEnabled = false
        autoLock = .oneMinute
    }
}
