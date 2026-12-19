import Foundation

/// Профиль клиента банка.
nonisolated struct UserProfile: Hashable, Codable, Sendable {
    nonisolated enum Tier: String, Codable, Sendable {
        case standard
        case premium
        case privateBanking

        var title: String {
            switch self {
            case .standard: "Стандарт"
            case .premium: "Премиум"
            case .privateBanking: "Private"
            }
        }
    }

    var firstName: String
    var lastName: String
    var phone: String
    var email: String
    var tier: Tier
    var customerSince: Date

    var fullName: String { "\(firstName) \(lastName)" }

    var initials: String {
        [firstName.first, lastName.first].compactMap { $0 }.map(String.init).joined().uppercased()
    }
}
