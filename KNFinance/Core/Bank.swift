//
//  Bank.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import Foundation
import SwiftUI

enum Profile: String, CaseIterable, Codable {
  case komron, somon
  var name: String { self == .komron ? "Комрон" : "Сомон" }
  var cardholder: String { self == .komron ? "KOMRON NAZAROV" : "SOMON" }
  var other: Profile { self == .komron ? .somon : .komron }
  var digits: String { self == .komron ? "4802" : "5127" }
}

/// Сумма в дирамах для экрана: «1 250,00 с.». Единственный формат денег в приложении.
func money(_ value: Int64) -> String { moneyText(Decimal(value)) }

/// Сумма с учётом режима «скрыть суммы».
func money(_ value: Int64, hidden: Bool) -> String { hidden ? "••••••" : money(value) }

func moneyText(_ dirams: Decimal) -> String {
  (dirams / 100).formatted(
    .number.locale(Locale(identifier: "ru_RU")).precision(.fractionLength(2))) + " с."
}

struct Operation: Identifiable, Codable, Equatable {
  let id, sender, recipient: String
  let amount: Int64
  let title, date: String
  /// Реквизит платежа (телефон или лицевой счёт); у переводов отсутствует.
  var detail: String? = nil
  /// Карта списания или зачисления (только локальный режим); `nil` — общий счёт.
  var card: String? = nil
  /// Карта зачисления у получателя. У прежних операций её нет, для них действует `card`.
  var toCard: String? = nil
  var time: Date { ISO8601DateFormatter().date(from: date) ?? .distantPast }
  func signed(_ p: Profile) -> Int64 { recipient == p.rawValue ? amount : -amount }
  /// Карта, которой операция касается у этого профиля.
  func card(for p: Profile) -> String? { recipient == p.rawValue ? toCard ?? card : card }
  func counterparty(_ p: Profile) -> String {
    let other = sender == p.rawValue ? recipient : sender
    return Profile(rawValue: other)?.name ?? title
  }
}

@MainActor @Observable final class Bank {
  let session: URLSession
  let defaults: UserDefaults
  private(set) var remote: Bool
  private(set) var address: String
  private(set) var pending: PendingTransfer?
  private(set) var syncing = false
  private(set) var sending = false
  private(set) var ready = false
  private var revision = 0
  var declined: String?
  private(set) var hasSnapshot = false
  /// Показывать историю ещё рано: сервер пока ни разу не ответил.
  var awaitsHistory: Bool { remote && !hasSnapshot }
  var recovered: Operation?
  var feedback = 0
  var profile: Profile { didSet { defaults.set(profile.rawValue, forKey: "bank.profile") } }
  private(set) var entries: [Operation] = []
  var problem: String?
  private(set) var blocked: [String: Bool]
  private(set) var limits: [String: Int64]
  private(set) var templates: [PaymentTemplate] = []
  private(set) var moves: [CardMove] = []
  private func lockKey(_ card: CardKind) -> String {
    card == .wallet ? profile.rawValue : profile.rawValue + "." + card.rawValue
  }
  func isLocked(_ card: CardKind) -> Bool { blocked[lockKey(card)] == true }
  var history: [Operation] {
    entries.filter { $0.sender == profile.rawValue || $0.recipient == profile.rawValue }.sorted {
      $0.date > $1.date
    }
  }
  var balance: Int64 { history.reduce(0) { $0 + $1.signed(profile) } }
  init(defaults: UserDefaults = .standard, session: URLSession = .shared, showcase: Bool = false) {
    self.session = session
    self.defaults = defaults
    prefersShowcase = showcase
    remote = defaults.bool(forKey: "bank.remote")
    address = defaults.string(forKey: "bank.address") ?? Self.defaultAddress
    profile = Profile(rawValue: defaults.string(forKey: "bank.profile") ?? "") ?? .komron
    blocked = defaults.dictionary(forKey: "bank.cards") as? [String: Bool] ?? [:]
    limits = (defaults.dictionary(forKey: "bank.limits") as? [String: NSNumber] ?? [:])
      .mapValues(\.int64Value)
    if let saved = defaults.data(forKey: "bank.pending") {
      do {
        let item = try JSONDecoder().decode(PendingTransfer.self, from: saved)
        pending = item
        remote = true
        address = item.base.absoluteString
        profile = item.body.sender
      } catch {
        problem = "Не удалось прочитать сохранённый запрос."
        return
      }
    }
    if showcase && !remote && defaults.data(forKey: Self.historyKey) == nil,
      let data = try? JSONEncoder().encode(Showcase.operations())
    {
      // Демо-данные подставляются только на пустое место: сохранённую историю не трогаем.
      defaults.set(data, forKey: Self.historyKey)
    }
    if !remote { loadLocal() }
    loadTemplates()
  }
  private static let defaultAddress = "http://127.0.0.1:18765"
  private static let historyKey = "bank.local.v1"
  /// При первом запуске вместо короткого seed.json показываем насыщенную демо-историю.
  private let prefersShowcase: Bool

  private func loadLocal() {
    do {
      if let saved = defaults.data(forKey: Self.historyKey) {
        entries = try JSONDecoder().decode([Operation].self, from: saved)
      } else if prefersShowcase {
        entries = Showcase.operations()
      } else {
        guard let url = Bundle.main.url(forResource: "seed", withExtension: "json") else {
          throw BankError("Не найдена стартовая история.")
        }
        let data = try Data(contentsOf: url)
        entries = try JSONDecoder().decode([Operation].self, from: data)
      }
      ready = true
    } catch { problem = "Не удалось прочитать историю." }
  }

  /// Убирает демо-данные: возвращает короткую стартовую историю.
  func clearShowcase() {
    guard let url = Bundle.main.url(forResource: "seed", withExtension: "json"),
      let data = try? Data(contentsOf: url),
      let ops = try? JSONDecoder().decode([Operation].self, from: data)
    else { return }
    replaceHistory(with: ops)
  }

  /// В истории сейчас демо-данные.
  var showsShowcase: Bool { entries.contains { $0.id.hasPrefix("demo-") } }

  /// Заменяет локальную историю демо-данными для показа (переводы, платежи, покупки за три месяца).
  func loadShowcase(now: Date = .now) {
    replaceHistory(with: Showcase.operations(now: now))
  }

  /// Заменяет локальную историю целиком. История общая для профилей,
  /// поэтому переводы между картами сбрасываются у всех.
  private func replaceHistory(with ops: [Operation]) {
    guard !remote, pending == nil, let data = try? JSONEncoder().encode(ops) else { return }
    defaults.set(data, forKey: Self.historyKey)
    for profile in Profile.allCases { defaults.removeObject(forKey: Self.movesKey(profile)) }
    moves = []
    entries = ops
    ready = true
    problem = nil
    feedback += 1
  }

  /// Удаляет всё, что приложение хранит на устройстве, и возвращает начальное состояние.
  /// `false`, пока статус отправленного перевода неизвестен: без записи о нём повтор списал бы деньги дважды.
  @discardableResult
  func eraseAll(alsoFrom others: [UserDefaults] = []) -> Bool {
    guard pending == nil, !sending else { return false }
    revision += 1
    LocalData.erase(from: [defaults] + others)
    profile = .komron
    remote = false
    address = Self.defaultAddress
    blocked = [:]
    limits = [:]
    entries = []
    hasSnapshot = false
    ready = false
    problem = nil
    declined = nil
    recovered = nil
    if prefersShowcase, let data = try? JSONEncoder().encode(Showcase.operations()) {
      defaults.set(data, forKey: Self.historyKey)
    }
    loadLocal()
    loadTemplates()
    return true
  }

  func configure(profile: Profile, remote: Bool, address: String) {
    guard pending == nil, !sending else { return }
    revision += 1
    self.profile = profile
    self.remote = remote
    self.address = address
    defaults.set(remote, forKey: "bank.remote")
    defaults.set(address, forKey: "bank.address")
    entries = []
    hasSnapshot = false
    ready = false
    problem = nil
    if !remote { loadLocal() }
    loadTemplates()
  }
  func refresh() async {
    guard remote, !syncing, !sending, let base = DemoAPI.baseURL(address) else { return }
    syncing = true
    defer { syncing = false }
    if let pending {
      do { recovered = try await resolve(pending) } catch let rejection as Rejection {
        declined = rejection.message
      } catch { problem = error.localizedDescription }
      return
    }
    let version = revision
    do {
      let snapshot = try await DemoAPI.history(base: base, profile: profile, session: session)
      guard version == revision else { return }
      hasSnapshot = true
      entries = snapshot
      ready = true
      problem = nil
    } catch {
      guard version == revision else { return }
      ready = false
      problem = "Нет связи с сервером. Обновим данные, когда она появится."
    }
  }
  func submit(amount: Int64, recipient: Profile, card: CardKind? = nil) async throws -> Operation {
    guard !sending, pending == nil, ready else { throw BankError("Дождитесь обновления счёта.") }
    try checkLimit(amount)
    let id = UUID().uuidString
    if !remote {
      let result = try sendLocal(amount: amount, recipient: recipient, key: id, card: card)
      feedback += 1
      return result
    }
    guard let base = DemoAPI.baseURL(address) else { throw BankError("Проверьте адрес сервера в демо-настройках.") }
    let item = PendingTransfer(
      base: base, body: RequestBody(id: id, sender: profile, recipient: recipient, amount: amount))
    defaults.set(try JSONEncoder().encode(item), forKey: "bank.pending")
    defaults.synchronize()
    pending = item
    return try await resolve(item)
  }
  private func resolve(_ item: PendingTransfer) async throws -> Operation {
    sending = true
    revision += 1
    defer { sending = false }
    do {
      let op = try await DemoAPI.post(item, session: session)
      if !entries.contains(where: { $0.id == op.id }) { entries.insert(op, at: 0) }
      pending = nil
      defaults.removeObject(forKey: "bank.pending")
      problem = nil
      feedback += 1
      return op
    } catch let error as Rejection {
      pending = nil
      defaults.removeObject(forKey: "bank.pending")
      ready = false
      throw error
    } catch {
      ready = false
      throw BankError("Проверяем статус перевода. При восстановлении связи появится квитанция.")
    }
  }
  func sendLocal(amount: Int64, recipient: Profile, key: String, card: CardKind? = nil) throws
    -> Operation
  {
    if let existing = entries.first(where: { $0.id == key }) {
      guard existing.sender == profile.rawValue, existing.recipient == recipient.rawValue,
        existing.amount == amount
      else { throw BankError("Параметры операции изменились.") }
      return existing
    }
    guard problem == nil, amount > 0, amount <= balance, recipient != profile else {
      throw BankError("Проверьте сумму и доступный остаток.")
    }
    try checkLimit(amount)
    try checkCard(card, amount: amount)
    let op = Operation(
      id: key, sender: profile.rawValue, recipient: recipient.rawValue,
      amount: amount, title: "Перевод", date: ISO8601DateFormatter().string(from: Date()),
      card: card?.rawValue, toCard: card == nil ? nil : Self.creditCard.rawValue)
    try append(op)
    return op
  }

  /// Перевод по номеру телефона в другой банк или клиенту без KNFinance (локальный режим).
  func sendToPhone(
    amount: Int64, phone: String, name: String? = nil, card: CardKind? = nil,
    key: String = UUID().uuidString, now: Date = .now
  ) throws -> Operation {
    guard !remote else { throw BankError("Перевод по номеру доступен в режиме «На устройстве».") }
    guard let number = PhoneNumber(phone) else { throw BankError("Проверьте номер телефона.") }
    if let existing = entries.first(where: { $0.id == key }) { return existing }
    guard ready, problem == nil, amount > 0 else { throw BankError("Проверьте сумму.") }
    guard amount <= balance else { throw BankError("Недостаточно средств на счёте.") }
    try checkLimit(amount, now: now)
    try checkCard(card, amount: amount)
    let op = Operation(
      id: key, sender: profile.rawValue, recipient: "phone:" + number.digits, amount: amount,
      title: name.flatMap { $0.isEmpty ? nil : $0 } ?? "Перевод по номеру",
      date: ISO8601DateFormatter().string(from: now), detail: number.display, card: card?.rawValue)
    try append(op)
    feedback += 1
    return op
  }

  private func append(_ op: Operation) throws {
    let updated = [op] + entries
    defaults.set(try JSONEncoder().encode(updated), forKey: Self.historyKey)
    entries = updated
  }

  // MARK: Платежи

  /// Оплата услуги со счёта. Повтор с тем же ключом возвращает исходную операцию.
  func pay(
    _ provider: Provider, account: String, amount: Int64, key: String = UUID().uuidString,
    card: CardKind? = nil, now: Date = .now
  ) throws -> Operation {
    guard !remote else {
      throw BankError("Оплата услуг доступна в режиме «На устройстве».")
    }
    guard let normalized = provider.normalize(account) else {
      throw BankError("Проверьте \(provider.fieldTitle.lowercased()).")
    }
    if let existing = entries.first(where: { $0.id == key }) { return existing }
    guard ready, problem == nil, amount > 0 else { throw BankError("Проверьте сумму.") }
    guard amount <= balance else { throw BankError("Недостаточно средств на счёте.") }
    try checkLimit(amount, now: now)
    try checkCard(card, amount: amount)
    let op = Operation(
      id: key, sender: profile.rawValue, recipient: provider.recipientID, amount: amount,
      title: provider.name, date: ISO8601DateFormatter().string(from: now),
      detail: provider.format(normalized), card: card?.rawValue)
    try append(op)
    feedback += 1
    return op
  }

  // MARK: Карты

  /// Входящие переводы зачисляются на основную карту получателя.
  static let creditCard = CardKind.physical

  /// Доля общих операций: на электронной карте одна пятая, на премиальной четверть, остальное на основной.
  private static let walletShare: Int64 = 5
  private static let premiumShare: Int64 = 4

  /// Остаток на карте. Общие операции делятся между картами как раньше,
  /// операции с выбранной картой и переводы между своими картами меняют только её.
  func cardBalance(_ card: CardKind) -> Int64 {
    let ops = history
    let shared = ops.filter { $0.card(for: profile) == nil }.reduce(0) { $0 + $1.signed(profile) }
    let wallet = shared / Self.walletShare
    let premium = shared / Self.premiumShare
    var value: Int64
    switch card {
    case .wallet: value = wallet
    case .physical: value = shared - wallet - premium
    case .premium: value = premium
    }
    value += ops.filter { $0.card(for: profile) == card.rawValue }.reduce(0) { $0 + $1.signed(profile) }
    for move in moves {
      if move.to == card.rawValue { value += move.amount }
      if move.from == card.rawValue { value -= move.amount }
    }
    return value
  }

  private func checkCard(_ card: CardKind?, amount: Int64) throws {
    guard let card else { return }
    guard !isLocked(card) else { throw BankError("Карта «\(card.name)» заблокирована.") }
    guard amount <= cardBalance(card) else {
      throw BankError("На карте «\(card.name)» недостаточно средств.")
    }
  }

  private static func movesKey(_ profile: Profile) -> String { "bank.moves." + profile.rawValue }

  /// Перевод между своими картами: общий баланс счёта не меняется.
  @discardableResult
  func move(_ amount: Int64, from: CardKind, to: CardKind, now: Date = .now) throws -> CardMove {
    guard from != to else { throw BankError("Выберите разные карты.") }
    guard amount > 0 else { throw BankError("Введите сумму.") }
    guard !isLocked(to) else { throw BankError("Карта «\(to.name)» заблокирована.") }
    try checkCard(from, amount: amount)
    let item = CardMove(from: from.rawValue, to: to.rawValue, amount: amount, date: now)
    moves.insert(item, at: 0)
    defaults.set(try JSONEncoder().encode(moves), forKey: Self.movesKey(profile))
    feedback += 1
    return item
  }

  private func loadMoves() {
    moves = defaults.data(forKey: Self.movesKey(profile))
      .flatMap { try? JSONDecoder().decode([CardMove].self, from: $0) } ?? []
  }

  // MARK: Лимиты

  /// Суточный лимит расходов профиля, `nil` — без лимита.
  var dailyLimit: Int64? { limits[profile.rawValue] }

  func setDailyLimit(_ value: Int64?) {
    limits[profile.rawValue] = value
    defaults.set(limits.mapValues { NSNumber(value: $0) }, forKey: "bank.limits")
  }

  /// Сколько потрачено за текущие сутки (переводы и платежи).
  func spentToday(now: Date = .now, calendar: Calendar = .current) -> Int64 {
    history.filter { $0.sender == profile.rawValue && calendar.isDate($0.time, inSameDayAs: now) }
      .reduce(0) { $0 + $1.amount }
  }

  func checkLimit(_ amount: Int64, now: Date = .now) throws {
    guard let limit = dailyLimit else { return }
    let left = limit - spentToday(now: now)
    guard amount <= left else {
      throw BankError("Превышен суточный лимит. Сегодня доступно ещё \(money(max(0, left))).")
    }
  }

  // MARK: Шаблоны

  private var templatesKey: String { "bank.templates." + profile.rawValue }

  private func loadTemplates() {
    loadMoves()
    templates = defaults.data(forKey: templatesKey)
      .flatMap { try? JSONDecoder().decode([PaymentTemplate].self, from: $0) } ?? []
  }

  func saveTemplate(_ template: PaymentTemplate) {
    templates.removeAll { $0.providerID == template.providerID && $0.account == template.account }
    templates.insert(template, at: 0)
    persistTemplates()
  }

  func removeTemplate(_ template: PaymentTemplate) {
    templates.removeAll { $0.id == template.id }
    persistTemplates()
  }

  private func persistTemplates() {
    if let data = try? JSONEncoder().encode(templates) { defaults.set(data, forKey: templatesKey) }
  }
  func toggleCard(_ card: CardKind) {
    blocked[lockKey(card)] = !isLocked(card)
    defaults.set(blocked, forKey: "bank.cards")
  }
}

/// Перевод между своими картами.
struct CardMove: Codable, Identifiable, Equatable {
  var id = UUID()
  let from: String
  let to: String
  let amount: Int64
  let date: Date
}

struct BankError: LocalizedError {
  let message: String
  init(_ message: String) { self.message = message }
  var errorDescription: String? { message }
}
