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

func money(_ value: Int64) -> String {
  (Decimal(value) / 100).formatted(
    .number.locale(Locale(identifier: "ru_RU")).precision(.fractionLength(2))) + " с."
}

struct Operation: Identifiable, Codable, Equatable {
  let id, sender, recipient: String
  let amount: Int64
  let title, date: String
  /// Реквизит платежа (телефон или лицевой счёт); у переводов отсутствует.
  var detail: String? = nil
  var time: Date { ISO8601DateFormatter().date(from: date) ?? .distantPast }
  func signed(_ p: Profile) -> Int64 { recipient == p.rawValue ? amount : -amount }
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
  var recovered: Operation?
  var feedback = 0
  var profile: Profile { didSet { defaults.set(profile.rawValue, forKey: "bank.profile") } }
  private(set) var entries: [Operation] = []
  var problem: String?
  private(set) var blocked: [String: Bool]
  private(set) var limits: [String: Int64]
  private(set) var templates: [PaymentTemplate] = []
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
  init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
    self.session = session
    self.defaults = defaults
    remote = defaults.bool(forKey: "bank.remote")
    address = defaults.string(forKey: "bank.address") ?? "http://127.0.0.1:18765"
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
    if !remote { loadLocal() }
    loadTemplates()
  }
  private func loadLocal() {
    do {
      let data =
        try defaults.data(forKey: "bank.local.v1")
        ?? Data(contentsOf: Bundle.main.url(forResource: "seed", withExtension: "json")!)
      entries = try JSONDecoder().decode([Operation].self, from: data)
      ready = true
    } catch { problem = "Не удалось прочитать историю." }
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
      problem = "Нет связи с API. Данные обновятся при подключении."
    }
  }
  func submit(amount: Int64, recipient: Profile) async throws -> Operation {
    guard !sending, pending == nil, ready else { throw BankError("Дождитесь обновления счёта.") }
    try checkLimit(amount)
    let id = UUID().uuidString
    if !remote {
      let result = try sendLocal(amount: amount, recipient: recipient, key: id)
      feedback += 1
      return result
    }
    guard let base = DemoAPI.baseURL(address) else { throw BankError("Проверьте адрес API.") }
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
  func sendLocal(amount: Int64, recipient: Profile, key: String) throws -> Operation {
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
    let op = Operation(
      id: key, sender: profile.rawValue, recipient: recipient.rawValue,
      amount: amount, title: "Перевод", date: ISO8601DateFormatter().string(from: Date()))
    try append(op)
    return op
  }

  private func append(_ op: Operation) throws {
    let updated = [op] + entries
    defaults.set(try JSONEncoder().encode(updated), forKey: "bank.local.v1")
    entries = updated
  }

  // MARK: Платежи

  /// Оплата услуги со счёта. Повтор с тем же ключом возвращает исходную операцию.
  func pay(
    _ provider: Provider, account: String, amount: Int64, key: String = UUID().uuidString,
    now: Date = .now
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
    let op = Operation(
      id: key, sender: profile.rawValue, recipient: provider.recipientID, amount: amount,
      title: provider.name, date: ISO8601DateFormatter().string(from: now),
      detail: provider.format(normalized))
    try append(op)
    feedback += 1
    return op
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

struct BankError: LocalizedError {
  let message: String
  init(_ message: String) { self.message = message }
  var errorDescription: String? { message }
}
