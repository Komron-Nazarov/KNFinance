import Foundation

/// Банковская карта, привязанная к счёту.
nonisolated struct Card: Identifiable, Hashable, Codable, Sendable {
    nonisolated enum Network: String, Codable, CaseIterable, Sendable {
        case visa
        case mastercard
        case kortiMilli

        var title: String {
            switch self {
            case .visa: "VISA"
            case .mastercard: "Mastercard"
            case .kortiMilli: "Корти Милли"
            }
        }
    }

    nonisolated enum Kind: String, Codable, Sendable {
        case debit
        case credit
        case virtual

        var title: String {
            switch self {
            case .debit: "Дебетовая"
            case .credit: "Кредитная"
            case .virtual: "Виртуальная"
            }
        }
    }

    /// Оформление карты.
    nonisolated enum Design: String, Codable, CaseIterable, Sendable {
        case midnight
        case ocean
        case sunset
        case emerald
        case graphite
        case gold
    }

    nonisolated struct Limits: Hashable, Codable, Sendable {
        var dailyPurchase: Decimal
        var dailyWithdrawal: Decimal
        var monthlyOnline: Decimal

        static let standard = Limits(dailyPurchase: 30_000, dailyWithdrawal: 10_000, monthlyOnline: 50_000)
    }

    let id: UUID
    var accountID: UUID
    var title: String
    var holderName: String
    /// Полный номер карты. В реальном приложении хранится только у процессинга — здесь для демо.
    var number: String
    var expiryMonth: Int
    var expiryYear: Int
    var network: Network
    var kind: Kind
    var design: Design
    var isFrozen: Bool
    var isContactlessEnabled: Bool
    var isOnlinePaymentsEnabled: Bool
    var isAbroadPaymentsEnabled: Bool
    var limits: Limits
    var cashbackPercent: Decimal

    init(
        id: UUID = UUID(),
        accountID: UUID,
        title: String,
        holderName: String,
        number: String,
        expiryMonth: Int,
        expiryYear: Int,
        network: Network,
        kind: Kind,
        design: Design,
        isFrozen: Bool = false,
        isContactlessEnabled: Bool = true,
        isOnlinePaymentsEnabled: Bool = true,
        isAbroadPaymentsEnabled: Bool = false,
        limits: Limits = .standard,
        cashbackPercent: Decimal = 1
    ) {
        self.id = id
        self.accountID = accountID
        self.title = title
        self.holderName = holderName
        self.number = number
        self.expiryMonth = expiryMonth
        self.expiryYear = expiryYear
        self.network = network
        self.kind = kind
        self.design = design
        self.isFrozen = isFrozen
        self.isContactlessEnabled = isContactlessEnabled
        self.isOnlinePaymentsEnabled = isOnlinePaymentsEnabled
        self.isAbroadPaymentsEnabled = isAbroadPaymentsEnabled
        self.limits = limits
        self.cashbackPercent = cashbackPercent
    }

    var last4: String { String(number.suffix(4)) }

    var maskedNumber: String { "•••• " + last4 }

    /// Номер, разбитый на группы по 4 цифры.
    var formattedNumber: String { CardNumberFormatter.format(number) }

    var expiry: String { String(format: "%02d/%02d", expiryMonth, expiryYear % 100) }
}
