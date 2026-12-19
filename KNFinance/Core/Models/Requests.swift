import Foundation

/// Получатель перевода.
nonisolated enum TransferDestination: Hashable, Sendable {
    /// Между своими счетами.
    case ownAccount(UUID)
    /// По номеру карты любого банка.
    case card(number: String)
    /// По номеру телефона.
    case phone(String, name: String?)

    var title: String {
        switch self {
        case .ownAccount: "Между своими счетами"
        case .card(let number): "На карту " + CardNumberFormatter.masked(number)
        case .phone(let phone, let name): name ?? PhoneFormatter.format(phone)
        }
    }
}

nonisolated struct TransferRequest: Hashable, Sendable {
    var sourceAccountID: UUID
    var destination: TransferDestination
    var amount: Decimal
    var comment: String
}

nonisolated struct PaymentRequest: Hashable, Sendable {
    var sourceAccountID: UUID
    var provider: PaymentProvider
    var accountField: String
    var amount: Decimal
}

/// Результат успешной операции — квитанция.
nonisolated struct Receipt: Identifiable, Hashable, Sendable {
    var id: UUID { transaction.id }
    var transaction: Transaction
    var fee: Money
    var recipient: String

    var shareText: String {
        """
        KN Finance — квитанция
        Операция: \(transaction.title)
        Получатель: \(recipient)
        Сумма: \(transaction.amount.magnitude.formatted())
        Комиссия: \(fee.formatted())
        Дата: \(transaction.date.formatted(date: .long, time: .shortened))
        Номер: \(transaction.reference)
        Статус: \(transaction.status.title)
        """
    }
}
