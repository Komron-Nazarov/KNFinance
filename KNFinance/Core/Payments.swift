//
//  Payments.swift
//  KNFinance
//
//  Каталог платежей, категории операций и шаблоны.
//

import Foundation
import SwiftUI

/// Группа поставщиков в каталоге платежей.
enum PaymentGroup: String, CaseIterable, Identifiable, Codable {
  case mobile, internet, utilities, tv, government
  var id: String { rawValue }
  var title: String {
    switch self {
    case .mobile: "Мобильная связь"
    case .internet: "Интернет"
    case .utilities: "Коммунальные"
    case .tv: "Телевидение"
    case .government: "Госуслуги"
    }
  }
  /// Короткое название для плитки.
  var shortTitle: String { self == .utilities ? "ЖКХ" : title }
  var symbol: String {
    switch self {
    case .mobile: "iphone.gen3"
    case .internet: "wifi"
    case .utilities: "house.fill"
    case .tv: "tv.fill"
    case .government: "building.columns.fill"
    }
  }
}

/// Поставщик услуг. Реквизит — номер телефона или лицевой счёт.
struct Provider: Identifiable, Hashable {
  enum Field: Hashable {
    case phone
    case account(digits: ClosedRange<Int>)
  }

  let id: String
  let name: String
  let group: PaymentGroup
  let field: Field
  let symbol: String

  var fieldTitle: String {
    switch field {
    case .phone: "Номер телефона"
    case .account: "Лицевой счёт"
    }
  }

  var placeholder: String {
    switch field {
    case .phone: "90 123 45 67"
    case .account(let digits): String(repeating: "0", count: digits.lowerBound)
    }
  }

  /// Оставляет только цифры; для телефона убирает код страны.
  nonisolated static func digits(_ input: String) -> String {
    var value = input.filter(\.isWholeNumber)
    if value.hasPrefix("992"), value.count == 12 { value.removeFirst(3) }
    return value
  }

  /// Проверяет реквизит и возвращает его в каноническом виде.
  func normalize(_ input: String) -> String? {
    let value = Self.digits(input)
    switch field {
    case .phone:
      return value.count == 9 ? value : nil
    case .account(let range):
      return range.contains(value.count) ? value : nil
    }
  }

  /// Красивое отображение реквизита: «+992 90 123 45 67».
  func format(_ normalized: String) -> String {
    guard case .phone = field, normalized.count == 9 else { return normalized }
    let chars = Array(normalized)
    func part(_ range: Range<Int>) -> String { String(chars[range]) }
    return "+992 \(part(0..<2)) \(part(2..<5)) \(part(5..<7)) \(part(7..<9))"
  }

  var recipientID: String { "pay." + id }

  /// Буква-монограмма для операторов связи.
  var mark: String? { group == .mobile ? String(name.prefix(1)) : nil }

  static let all: [Provider] = [
    Provider(id: "tcell", name: "Tcell", group: .mobile, field: .phone, symbol: "antenna.radiowaves.left.and.right"),
    Provider(id: "megafon", name: "MegaFon", group: .mobile, field: .phone, symbol: "antenna.radiowaves.left.and.right"),
    Provider(id: "babilon-m", name: "Babilon-Mobile", group: .mobile, field: .phone, symbol: "antenna.radiowaves.left.and.right"),
    Provider(id: "zet", name: "ZET-Mobile", group: .mobile, field: .phone, symbol: "antenna.radiowaves.left.and.right"),
    Provider(id: "home-net", name: "Домашний интернет", group: .internet,
             field: .account(digits: 6...10), symbol: "wifi"),
    Provider(id: "fiber", name: "Оптоволокно", group: .internet,
             field: .account(digits: 6...10), symbol: "network"),
    Provider(id: "power", name: "Электроэнергия", group: .utilities,
             field: .account(digits: 8...12), symbol: "bolt.fill"),
    Provider(id: "water", name: "Водоснабжение", group: .utilities,
             field: .account(digits: 6...12), symbol: "drop.fill"),
    Provider(id: "gas", name: "Газ", group: .utilities,
             field: .account(digits: 6...12), symbol: "flame.fill"),
    Provider(id: "tv", name: "Цифровое ТВ", group: .tv,
             field: .account(digits: 6...10), symbol: "tv.fill"),
    Provider(id: "tax", name: "Налоги и сборы", group: .government,
             field: .account(digits: 9...12), symbol: "building.columns.fill"),
    Provider(id: "fines", name: "Штрафы ГАИ", group: .government,
             field: .account(digits: 8...12), symbol: "car.fill"),
  ]

  static func with(recipient: String) -> Provider? {
    guard recipient.hasPrefix("pay.") else { return nil }
    let id = String(recipient.dropFirst(4))
    return all.first { $0.id == id }
  }

  /// Оператор по коду номера (демо-распределение кодов).
  static func mobile(for normalized: String) -> Provider? {
    guard normalized.count >= 2 else { return nil }
    let code = normalized.prefix(2)
    let map: [String: String] = [
      "93": "tcell", "92": "tcell", "88": "megafon", "90": "megafon",
      "91": "babilon-m", "98": "babilon-m", "55": "zet", "50": "zet",
    ]
    return map[String(code)].flatMap { id in all.first { $0.id == id } }
  }
}

/// Категория операции для аналитики и иконок.
enum SpendCategory: String, CaseIterable, Identifiable {
  case transfers, mobile, internet, utilities, entertainment, government, shopping, income, refund
  var id: String { rawValue }

  var title: String {
    switch self {
    case .transfers: "Переводы"
    case .mobile: "Связь"
    case .internet: "Интернет"
    case .utilities: "Коммунальные"
    case .entertainment: "Развлечения"
    case .government: "Госуслуги"
    case .shopping: "Покупки"
    case .income: "Пополнения"
    case .refund: "Возвраты"
    }
  }

  var symbol: String {
    switch self {
    case .transfers: "arrow.left.arrow.right"
    case .mobile: "iphone.gen3"
    case .internet: "wifi"
    case .utilities: "house.fill"
    case .entertainment: "tv.fill"
    case .government: "building.columns.fill"
    case .shopping: "bag.fill"
    case .income: "arrow.down.to.line"
    case .refund: "arrow.uturn.backward"
    }
  }

  /// Основной оттенок категории.
  var tint: Color { tone[0] }

  /// Пара тональных цветов для градиентов и объёмных диаграмм.
  var tone: [Color] {
    switch self {
    case .transfers: Tone.red
    case .mobile: Tone.coral
    case .internet: Tone.slate
    case .utilities: Tone.amber
    case .entertainment: Tone.plum
    case .government: Tone.graphite
    case .shopping: Tone.teal
    case .income: Tone.sea
    case .refund: Tone.sea
    }
  }

}

/// Фильтр истории по способу оплаты.
enum PaymentMethodFilter: Hashable, CaseIterable {
  case all, card(CardKind), account, phone

  static var allCases: [PaymentMethodFilter] {
    [.all] + CardKind.allCases.map { .card($0) } + [.account, .phone]
  }

  var title: String {
    switch self {
    case .all: "Все способы"
    case .card(let card): "Карта " + card.name
    case .account: "Счёт"
    case .phone: "По номеру"
    }
  }

  var symbol: String {
    switch self {
    case .all: "square.stack"
    case .card: "creditcard"
    case .account: "building.columns"
    case .phone: "phone"
    }
  }

  func matches(_ op: Operation, for profile: Profile? = nil) -> Bool {
    let used = profile.map { op.card(for: $0) } ?? op.card
    return switch self {
    case .all: true
    case .card(let card): used == card.rawValue
    case .account: used == nil && !op.recipient.hasPrefix("phone:")
    case .phone: op.recipient.hasPrefix("phone:")
    }
  }
}

/// Фильтр истории по периоду.
enum PeriodFilter: String, CaseIterable, Hashable {
  case all = "За всё время"
  case today = "Сегодня"
  case week = "7 дней"
  case month = "Этот месяц"
  case quarter = "3 месяца"

  func contains(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> Bool {
    switch self {
    case .all: return true
    case .today: return calendar.isDate(date, inSameDayAs: now)
    case .week:
      guard let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) else { return true }
      return date >= start
    case .month: return calendar.isDate(date, equalTo: now, toGranularity: .month)
    case .quarter:
      guard let start = calendar.date(byAdding: .month, value: -3, to: now) else { return true }
      return date >= start
    }
  }
}

extension Operation {
  /// Способ оплаты или зачисления для истории: карта, счёт, номер телефона.
  func method(for profile: Profile) -> String {
    let incoming = recipient == profile.rawValue
    if let card = card(for: profile).flatMap(CardKind.init(rawValue:)) {
      return (incoming ? "На карту " : "Карта ") + card.name + " •• " + card.digits(profile)
    }
    if recipient.hasPrefix("phone:") { return "По номеру " + (detail ?? "") }
    if incoming { return "На счёт" }
    if Provider.with(recipient: recipient) != nil { return "Со счёта" + (detail.map { " · " + $0 } ?? "") }
    return "Со счёта"
  }

  /// Категория с точки зрения выбранного профиля.
  func category(for profile: Profile) -> SpendCategory {
    let incoming = recipient == profile.rawValue
    if let provider = Provider.with(recipient: recipient) {
      switch provider.group {
      case .mobile: return .mobile
      case .internet: return .internet
      case .utilities: return .utilities
      case .tv: return .entertainment
      case .government: return .government
      }
    }
    if Profile(rawValue: sender) != nil && Profile(rawValue: recipient) != nil { return .transfers }
    if recipient.hasPrefix("phone:") { return .transfers }
    if incoming { return sender == "shop" ? .refund : .income }
    return .shopping
  }
}

/// Сохранённый платёж для повтора в одно касание.
struct PaymentTemplate: Codable, Identifiable, Hashable {
  var id = UUID()
  var providerID: String
  var account: String
  var amount: Int64
  var name: String

  var provider: Provider? { Provider.all.first { $0.id == providerID } }
}

/// Траты по категориям за период.
struct CategorySpend: Identifiable, Equatable {
  let category: SpendCategory
  var amount: Int64
  var count: Int
  var id: SpendCategory { category }

  /// Исходящие суммы по категориям за месяц, содержащий `month`, по убыванию.
  static func month(
    _ operations: [Operation], profile: Profile, month: Date, calendar: Calendar = .current
  ) -> [CategorySpend] {
    guard let interval = calendar.dateInterval(of: .month, for: month) else { return [] }
    var totals: [SpendCategory: CategorySpend] = [:]
    for op in operations where op.sender == profile.rawValue && interval.contains(op.time) {
      let category = op.category(for: profile)
      totals[category, default: CategorySpend(category: category, amount: 0, count: 0)].amount += op.amount
      totals[category]?.count += 1
    }
    return totals.values.sorted { $0.amount == $1.amount ? $0.category.rawValue < $1.category.rawValue : $0.amount > $1.amount }
  }
}
