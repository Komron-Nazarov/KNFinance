import Foundation

/// Денежная сумма в конкретной валюте. Хранится в `Decimal`, чтобы избежать ошибок округления `Double`.
nonisolated struct Money: Hashable, Codable, Sendable, Comparable {
    var amount: Decimal
    var currency: Currency

    init(_ amount: Decimal, _ currency: Currency = .tjs) {
        self.amount = amount
        self.currency = currency
    }

    static func zero(_ currency: Currency = .tjs) -> Money { Money(0, currency) }

    var isNegative: Bool { amount < 0 }
    var isPositive: Bool { amount > 0 }
    var isZero: Bool { amount == 0 }

    var magnitude: Money { Money(amount < 0 ? -amount : amount, currency) }

    var doubleValue: Double { NSDecimalNumber(decimal: amount).doubleValue }

    /// Округление до копеек (банковское округление).
    func rounded(scale: Int = 2) -> Money {
        var value = amount
        var result = Decimal()
        NSDecimalRound(&result, &value, scale, .bankers)
        return Money(result, currency)
    }

    static func + (lhs: Money, rhs: Money) -> Money {
        precondition(lhs.currency == rhs.currency, "Нельзя складывать разные валюты")
        return Money(lhs.amount + rhs.amount, lhs.currency)
    }

    static func - (lhs: Money, rhs: Money) -> Money {
        precondition(lhs.currency == rhs.currency, "Нельзя вычитать разные валюты")
        return Money(lhs.amount - rhs.amount, lhs.currency)
    }

    static prefix func - (value: Money) -> Money {
        Money(-value.amount, value.currency)
    }

    static func * (lhs: Money, rhs: Decimal) -> Money {
        Money(lhs.amount * rhs, lhs.currency)
    }

    static func < (lhs: Money, rhs: Money) -> Bool {
        precondition(lhs.currency == rhs.currency, "Нельзя сравнивать разные валюты")
        return lhs.amount < rhs.amount
    }
}
