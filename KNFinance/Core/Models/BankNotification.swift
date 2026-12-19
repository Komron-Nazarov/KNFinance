import Foundation

/// Уведомление в ленте приложения.
nonisolated struct BankNotification: Identifiable, Hashable, Codable, Sendable {
    nonisolated enum Kind: String, Codable, Sendable {
        case transaction
        case security
        case promo
        case system

        var systemImage: String {
            switch self {
            case .transaction: "arrow.left.arrow.right.circle.fill"
            case .security: "lock.shield.fill"
            case .promo: "gift.fill"
            case .system: "bell.badge.fill"
            }
        }
    }

    let id: UUID
    var title: String
    var body: String
    var date: Date
    var kind: Kind
    var isRead: Bool

    init(id: UUID = UUID(), title: String, body: String, date: Date = .now, kind: Kind, isRead: Bool = false) {
        self.id = id
        self.title = title
        self.body = body
        self.date = date
        self.kind = kind
        self.isRead = isRead
    }
}
