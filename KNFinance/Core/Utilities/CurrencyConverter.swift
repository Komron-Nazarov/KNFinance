import Foundation

/// Конвертация валют по курсам банка (через сомони).
nonisolated struct CurrencyConverter: Sendable {
    var rates: [ExchangeRate]

    func rate(for currency: Currency) -> ExchangeRate? {
        rates.first { $0.currency == currency }
    }

    /// Конвертирует сумму в другую валюту.
    /// Клиент продаёт исходную валюту по курсу покупки банка и покупает целевую по курсу продажи.
    func convert(_ money: Money, to target: Currency) -> Money? {
        if money.currency == target { return money }
        let inTJS: Decimal
        if money.currency == .tjs {
            inTJS = money.amount
        } else {
            guard let rate = rate(for: money.currency) else { return nil }
            inTJS = money.amount * rate.buy
        }
        if target == .tjs {
            return Money(inTJS, .tjs).rounded()
        }
        guard let rate = rate(for: target), rate.sell > 0 else { return nil }
        return Money(inTJS / rate.sell, target).rounded()
    }

    /// Сумма всех денег в одной валюте (по среднему курсу) — для итогового баланса.
    func total(of amounts: [Money], in target: Currency) -> Money {
        let total = amounts.reduce(Decimal(0)) { partial, money in
            partial + (midConvert(money, to: target)?.amount ?? 0)
        }
        return Money(total, target).rounded()
    }

    private func midConvert(_ money: Money, to target: Currency) -> Money? {
        if money.currency == target { return money }
        let inTJS: Decimal
        if money.currency == .tjs {
            inTJS = money.amount
        } else {
            guard let rate = rate(for: money.currency) else { return nil }
            inTJS = money.amount * rate.mid
        }
        if target == .tjs { return Money(inTJS, .tjs) }
        guard let rate = rate(for: target), rate.mid > 0 else { return nil }
        return Money(inTJS / rate.mid, target)
    }
}
