import Foundation

/// Операция по счёту.
nonisolated struct Transaction: Identifiable, Hashable, Codable, Sendable {
    nonisolated enum Status: String, Codable, Sendable {
        case completed
        case pending
        case declined

        var title: String {
            switch self {
            case .completed: "Выполнено"
            case .pending: "В обработке"
            case .declined: "Отклонено"
            }
        }
    }

    nonisolated enum Kind: String, Codable, Sendable {
        case purchase
        case transfer
        case payment
        case income
        case exchange
        case withdrawal
    }

    let id: UUID
    var accountID: UUID
    var cardID: UUID?
    var title: String
    var subtitle: String?
    /// Сумма со знаком: отрицательная — списание, положительная — зачисление.
    var amount: Money
    var date: Date
    var category: TransactionCategory
    var kind: Kind
    var status: Status
    var cashback: Money?
    var reference: String

    init(
        id: UUID = UUID(),
        accountID: UUID,
        cardID: UUID? = nil,
        title: String,
        subtitle: String? = nil,
        amount: Money,
        date: Date = .now,
        category: TransactionCategory,
        kind: Kind,
        status: Status = .completed,
        cashback: Money? = nil,
        reference: String = Transaction.makeReference()
    ) {
        self.id = id
        self.accountID = accountID
        self.cardID = cardID
        self.title = title
        self.subtitle = subtitle
        self.amount = amount
        self.date = date
        self.category = category
        self.kind = kind
        self.status = status
        self.cashback = cashback
        self.reference = reference
    }

    var isIncome: Bool { amount.isPositive }

    nonisolated static func makeReference() -> String {
        let digits = (0..<12).map { _ in String(Int.random(in: 0...9)) }.joined()
        return "KN" + digits
    }
}
