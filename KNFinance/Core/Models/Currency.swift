import Foundation

/// Валюты, которые поддерживает банк.
nonisolated enum Currency: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case tjs = "TJS"
    case usd = "USD"
    case eur = "EUR"
    case rub = "RUB"

    var id: String { rawValue }

    var code: String { rawValue }

    var symbol: String {
        switch self {
        case .tjs: "смн"
        case .usd: "$"
        case .eur: "€"
        case .rub: "₽"
        }
    }

    var flag: String {
        switch self {
        case .tjs: "🇹🇯"
        case .usd: "🇺🇸"
        case .eur: "🇪🇺"
        case .rub: "🇷🇺"
        }
    }

    var localizedName: String {
        switch self {
        case .tjs: "Таджикский сомони"
        case .usd: "Доллар США"
        case .eur: "Евро"
        case .rub: "Российский рубль"
        }
    }

    /// Количество знаков после запятой.
    var fractionDigits: Int { 2 }
}
