import Foundation

/// Банковский счёт клиента.
nonisolated struct Account: Identifiable, Hashable, Codable, Sendable {
    nonisolated enum Kind: String, Codable, CaseIterable, Sendable {
        case current
        case savings
        case deposit
        case credit

        var title: String {
            switch self {
            case .current: "Текущий счёт"
            case .savings: "Накопительный счёт"
            case .deposit: "Депозит"
            case .credit: "Кредитный счёт"
            }
        }

        var systemImage: String {
            switch self {
            case .current: "creditcard"
            case .savings: "banknote"
            case .deposit: "building.columns"
            case .credit: "percent"
            }
        }
    }

    let id: UUID
    var name: String
    var kind: Kind
    var balance: Money
    /// Номер счёта (20 цифр).
    var number: String
    var isPrimary: Bool
    /// Годовая ставка в процентах (для накопительных и депозитов).
    var interestRate: Decimal?
    /// Кредитный лимит (для кредитных счетов).
    var creditLimit: Money?
    var openedAt: Date

    init(
        id: UUID = UUID(),
        name: String,
        kind: Kind,
        balance: Money,
        number: String,
        isPrimary: Bool = false,
        interestRate: Decimal? = nil,
        creditLimit: Money? = nil,
        openedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.kind = kind
        self.balance = balance
        self.number = number
        self.isPrimary = isPrimary
        self.interestRate = interestRate
        self.creditLimit = creditLimit
        self.openedAt = openedAt
    }

    var currency: Currency { balance.currency }

    /// Сумма, доступная для списания с учётом кредитного лимита.
    var available: Money {
        guard let creditLimit, creditLimit.currency == balance.currency else { return balance }
        return balance + creditLimit
    }

    /// Последние 4 цифры номера счёта для отображения.
    var maskedNumber: String { "•• " + String(number.suffix(4)) }

    /// Можно ли списывать деньги с этого счёта напрямую.
    var allowsDebit: Bool { kind != .deposit }
}
