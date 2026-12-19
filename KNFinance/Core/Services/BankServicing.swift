import Foundation

/// Ошибки банковских операций с понятными пользователю сообщениями.
nonisolated enum BankError: LocalizedError, Equatable, Sendable {
    case invalidAmount
    case insufficientFunds
    case sameAccount
    case accountNotFound
    case debitNotAllowed
    case invalidCardNumber
    case invalidPhone
    case invalidRequisite
    case cardFrozen
    case limitExceeded(Money)
    case amountOutOfRange(min: Money, max: Money)
    case invalidOTP
    case conversionUnavailable
    case network

    var errorDescription: String? {
        switch self {
        case .invalidAmount: "Введите корректную сумму"
        case .insufficientFunds: "Недостаточно средств на счёте"
        case .sameAccount: "Выберите разные счета для перевода"
        case .accountNotFound: "Счёт не найден"
        case .debitNotAllowed: "С этого счёта нельзя списывать средства"
        case .invalidCardNumber: "Проверьте номер карты"
        case .invalidPhone: "Проверьте номер телефона"
        case .invalidRequisite: "Проверьте реквизиты платежа"
        case .cardFrozen: "Карта заблокирована. Разблокируйте её в настройках карты"
        case .limitExceeded(let limit): "Превышен лимит разовой операции: \(limit.formatted())"
        case .amountOutOfRange(let min, let max): "Сумма должна быть от \(min.formatted()) до \(max.formatted())"
        case .invalidOTP: "Неверный код из SMS"
        case .conversionUnavailable: "Курс для этой валюты временно недоступен"
        case .network: "Нет соединения с банком. Попробуйте ещё раз"
        }
    }
}

/// Все данные клиента, загружаемые при входе.
nonisolated struct BankSnapshot: Sendable {
    var profile: UserProfile
    var accounts: [Account]
    var cards: [Card]
    var transactions: [Transaction]
    var contacts: [Contact]
    var providers: [PaymentProvider]
    var templates: [PaymentTemplate]
    var goals: [SavingsGoal]
    var rates: [ExchangeRate]
    var notifications: [BankNotification]
}

/// Контракт API банка. В продакшене реализуется сетевым клиентом, в демо и тестах — `MockBankService`.
protocol BankServicing: AnyObject {
    /// Отправляет SMS с одноразовым кодом.
    func requestOTP(phone: String) async throws
    /// Проверяет код и возвращает профиль клиента.
    func verifyOTP(phone: String, code: String) async throws -> UserProfile
    /// Загружает все данные клиента.
    func loadSnapshot() async throws -> BankSnapshot
    /// Подтверждает перевод на стороне банка и возвращает номер операции.
    func submitTransfer(_ request: TransferRequest) async throws -> String
    /// Подтверждает платёж на стороне банка и возвращает номер операции.
    func submitPayment(_ request: PaymentRequest) async throws -> String
    /// Сохраняет изменения настроек карты.
    func updateCard(_ card: Card) async throws -> Card
}
