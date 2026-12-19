import Foundation

/// Группа поставщиков услуг.
nonisolated enum PaymentCategory: String, Codable, CaseIterable, Identifiable, Hashable, Sendable {
    case mobile
    case internet
    case utilities
    case tv
    case taxes
    case education
    case transport
    case government

    var id: String { rawValue }

    var title: String {
        switch self {
        case .mobile: "Мобильная связь"
        case .internet: "Интернет"
        case .utilities: "Коммунальные услуги"
        case .tv: "Телевидение"
        case .taxes: "Налоги и штрафы"
        case .education: "Образование"
        case .transport: "Транспорт"
        case .government: "Госуслуги"
        }
    }

    var systemImage: String {
        switch self {
        case .mobile: "iphone"
        case .internet: "wifi"
        case .utilities: "lightbulb.fill"
        case .tv: "tv.fill"
        case .taxes: "doc.text.fill"
        case .education: "graduationcap.fill"
        case .transport: "bus.fill"
        case .government: "building.columns.fill"
        }
    }

    var transactionCategory: TransactionCategory {
        switch self {
        case .mobile, .internet, .tv: .mobile
        case .utilities: .utilities
        case .education: .education
        case .transport: .transport
        case .taxes, .government: .other
        }
    }
}

/// Поставщик услуг, которому можно заплатить.
nonisolated struct PaymentProvider: Identifiable, Hashable, Codable, Sendable {
    let id: String
    var name: String
    var category: PaymentCategory
    /// Подпись поля с реквизитом (номер телефона, лицевой счёт…).
    var accountFieldTitle: String
    var accountFieldPlaceholder: String
    var isPhoneNumber: Bool
    var minAmount: Decimal
    var maxAmount: Decimal
    var commissionPercent: Decimal

    init(
        id: String,
        name: String,
        category: PaymentCategory,
        accountFieldTitle: String,
        accountFieldPlaceholder: String,
        isPhoneNumber: Bool = false,
        minAmount: Decimal = 1,
        maxAmount: Decimal = 50_000,
        commissionPercent: Decimal = 0
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.accountFieldTitle = accountFieldTitle
        self.accountFieldPlaceholder = accountFieldPlaceholder
        self.isPhoneNumber = isPhoneNumber
        self.minAmount = minAmount
        self.maxAmount = maxAmount
        self.commissionPercent = commissionPercent
    }
}

/// Сохранённый шаблон платежа.
nonisolated struct PaymentTemplate: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var name: String
    var providerID: String
    var accountField: String
    var amount: Decimal

    init(id: UUID = UUID(), name: String, providerID: String, accountField: String, amount: Decimal) {
        self.id = id
        self.name = name
        self.providerID = providerID
        self.accountField = accountField
        self.amount = amount
    }
}
