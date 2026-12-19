import Foundation

/// Курс валюты относительно сомони (TJS).
nonisolated struct ExchangeRate: Identifiable, Hashable, Codable, Sendable {
    var currency: Currency
    /// Банк покупает 1 единицу валюты за `buy` сомони.
    var buy: Decimal
    /// Банк продаёт 1 единицу валюты за `sell` сомони.
    var sell: Decimal
    /// Изменение за день в процентах.
    var change: Double
    /// История курса продажи за последние дни (для графика).
    var history: [Double]

    var id: Currency { currency }

    var mid: Decimal { (buy + sell) / 2 }
}
