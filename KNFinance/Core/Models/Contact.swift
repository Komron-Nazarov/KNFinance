import Foundation

/// Получатель переводов.
nonisolated struct Contact: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var name: String
    var phone: String
    var isFavorite: Bool
    var bankName: String

    init(id: UUID = UUID(), name: String, phone: String, isFavorite: Bool = false, bankName: String = "KN Finance") {
        self.id = id
        self.name = name
        self.phone = phone
        self.isFavorite = isFavorite
        self.bankName = bankName
    }

    var initials: String {
        name.split(separator: " ")
            .prefix(2)
            .compactMap(\.first)
            .map(String.init)
            .joined()
            .uppercased()
    }

    var firstName: String { name.split(separator: " ").first.map(String.init) ?? name }
}
