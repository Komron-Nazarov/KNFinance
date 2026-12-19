import Foundation
import Observation

/// Экраны внутри навигационных стеков.
enum Route: Hashable {
    case account(UUID)
    case card(UUID)
    case transaction(UUID)
    case analytics
    case goals
    case rates
    case notifications
    case settings
    case security
    case support
    case templates
}

/// Модальные сценарии (переводы, платежи и т.п.).
enum SheetRoute: Identifiable, Hashable {
    case transfer(TransferPreset)
    case payment(providerID: String?, templateID: UUID?)
    case qrScanner
    case exchange
    case topUpGoal(UUID)
    case newGoal
    case issueCard

    var id: String {
        switch self {
        case .transfer(let preset): "transfer-\(preset.hashValue)"
        case .payment(let provider, let template): "payment-\(provider ?? "")-\(template?.uuidString ?? "")"
        case .qrScanner: "qr"
        case .exchange: "exchange"
        case .topUpGoal(let id): "goal-\(id)"
        case .newGoal: "new-goal"
        case .issueCard: "issue-card"
        }
    }
}

/// Начальные параметры экрана перевода.
nonisolated struct TransferPreset: Hashable, Sendable {
    enum Mode: String, CaseIterable, Identifiable, Sendable {
        case phone
        case card
        case own

        var id: String { rawValue }

        var title: String {
            switch self {
            case .phone: "По телефону"
            case .card: "На карту"
            case .own: "Между счетами"
            }
        }
    }

    var mode: Mode = .phone
    var contactID: UUID?
    var sourceAccountID: UUID?
    var destinationAccountID: UUID?
    var cardNumber: String?
    var amount: Decimal?
}

enum AppTab: Hashable {
    case home
    case payments
    case history
    case chat
    case profile
}

/// Навигация приложения: выбранная вкладка, стеки и модальные окна.
@Observable
final class AppRouter {
    var selectedTab: AppTab = .home
    var homePath: [Route] = []
    var paymentsPath: [Route] = []
    var historyPath: [Route] = []
    var profilePath: [Route] = []
    var sheet: SheetRoute?

    init() {}

    func present(_ sheet: SheetRoute) {
        self.sheet = sheet
    }

    func reset() {
        selectedTab = .home
        homePath = []
        paymentsPath = []
        historyPath = []
        profilePath = []
        sheet = nil
    }
}
