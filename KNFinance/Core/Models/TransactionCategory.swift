import Foundation
import SwiftUI
import UIKit

/// Категория операции — используется в истории, аналитике и кешбэке.
nonisolated enum TransactionCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case groceries
    case restaurants
    case transport
    case shopping
    case utilities
    case mobile
    case entertainment
    case health
    case travel
    case education
    case transfers
    case salary
    case cashback
    case other

    var id: String { rawValue }

    var title: String {
        switch self {
        case .groceries: "Супермаркеты"
        case .restaurants: "Кафе и рестораны"
        case .transport: "Транспорт"
        case .shopping: "Покупки"
        case .utilities: "ЖКХ"
        case .mobile: "Связь и интернет"
        case .entertainment: "Развлечения"
        case .health: "Здоровье"
        case .travel: "Путешествия"
        case .education: "Образование"
        case .transfers: "Переводы"
        case .salary: "Зарплата"
        case .cashback: "Кешбэк"
        case .other: "Другое"
        }
    }

    var systemImage: String {
        switch self {
        case .groceries: "cart.fill"
        case .restaurants: "fork.knife"
        case .transport: "car.fill"
        case .shopping: "bag.fill"
        case .utilities: "house.fill"
        case .mobile: "antenna.radiowaves.left.and.right"
        case .entertainment: "popcorn.fill"
        case .health: "cross.case.fill"
        case .travel: "airplane"
        case .education: "graduationcap.fill"
        case .transfers: "arrow.left.arrow.right"
        case .salary: "briefcase.fill"
        case .cashback: "gift.fill"
        case .other: "ellipsis"
        }
    }

    var color: Color {
        switch self {
        case .groceries: .green
        case .restaurants: .orange
        case .transport: .blue
        case .shopping: .pink
        case .utilities: .brown
        case .mobile: .cyan
        case .entertainment: .purple
        case .health: .red
        case .travel: .teal
        case .education: .indigo
        case .transfers: .gray
        case .salary: .mint
        case .cashback: .yellow
        case .other: .secondary
        }
    }

    /// Учитывается ли категория в аналитике расходов.
    var isSpending: Bool {
        switch self {
        case .transfers, .salary, .cashback: false
        default: true
        }
    }
}
