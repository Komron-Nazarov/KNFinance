//
//  FeaturesTests.swift
//  KNFinanceTests
//

import Foundation
import Testing

@testable import KNFinance

@MainActor struct PaymentsTests {
  private func makeBank() -> (Bank, UserDefaults) {
    let name = "features-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defaults.removePersistentDomain(forName: name)
    return (Bank(defaults: defaults), defaults)
  }

  private func provider(_ id: String) throws -> Provider {
    try #require(Provider.all.first { $0.id == id })
  }

  @Test func phoneNumbersAreNormalizedAndFormatted() throws {
    let tcell = try provider("tcell")
    #expect(tcell.normalize("+992 93 123 45 67") == "931234567")
    #expect(tcell.normalize("93-123-45-67") == "931234567")
    #expect(tcell.normalize("93123456") == nil)
    #expect(tcell.format("931234567") == "+992 93 123 45 67")
    #expect(Provider.mobile(for: "931234567")?.id == "tcell")
    #expect(Provider.mobile(for: "551234567")?.id == "zet")
    #expect(Provider.mobile(for: "111234567") == nil)
  }

  @Test func accountNumbersRespectLength() throws {
    let power = try provider("power")
    #expect(power.normalize("1234567") == nil)
    #expect(power.normalize("12345678") == "12345678")
    #expect(power.normalize("1234567890123") == nil)
  }

  @Test func paymentDebitsAccountAndIsIdempotent() throws {
    let (bank, defaults) = makeBank()
    let tcell = try provider("tcell")
    let op = try bank.pay(tcell, account: "93 123 45 67", amount: 2_000, key: "pay-1")
    #expect(bank.balance == 246_000)
    #expect(op.recipient == "pay.tcell" && op.detail == "+992 93 123 45 67")
    #expect(op.category(for: .komron) == .mobile)
    #expect(try bank.pay(tcell, account: "931234567", amount: 2_000, key: "pay-1") == op)
    #expect(bank.balance == 246_000)
    #expect(Bank(defaults: defaults).balance == 246_000)
    #expect(throws: BankError.self) { try bank.pay(tcell, account: "12", amount: 100) }
    #expect(throws: BankError.self) { try bank.pay(tcell, account: "931234567", amount: 9_999_999) }
  }

  @Test func dailyLimitCoversTransfersAndPayments() throws {
    let (bank, defaults) = makeBank()
    bank.setDailyLimit(5_000)
    let water = try provider("water")
    _ = try bank.pay(water, account: "123456", amount: 3_000)
    #expect(bank.spentToday() == 3_000)
    #expect(throws: BankError.self) { try bank.sendLocal(amount: 2_500, recipient: .somon, key: "t") }
    _ = try bank.sendLocal(amount: 2_000, recipient: .somon, key: "t2")
    #expect(throws: BankError.self) { try bank.pay(water, account: "123456", amount: 1) }
    #expect(Bank(defaults: defaults).dailyLimit == 5_000)
    bank.setDailyLimit(nil)
    _ = try bank.pay(water, account: "123456", amount: 1)
  }

  @Test func templatesAreDeduplicatedPerProfile() {
    let (bank, defaults) = makeBank()
    bank.saveTemplate(PaymentTemplate(providerID: "tcell", account: "931234567", amount: 1_000, name: "Мама"))
    bank.saveTemplate(PaymentTemplate(providerID: "tcell", account: "931234567", amount: 2_000, name: "Мама"))
    #expect(bank.templates.count == 1 && bank.templates.first?.amount == 2_000)
    let restored = Bank(defaults: defaults)
    #expect(restored.templates.count == 1)
    restored.configure(profile: .somon, remote: false, address: restored.address)
    #expect(restored.templates.isEmpty)
    restored.configure(profile: .komron, remote: false, address: restored.address)
    restored.removeTemplate(restored.templates[0])
    #expect(restored.templates.isEmpty)
  }

  @Test func ownTransfersMoveMoneyBetweenCardsOnly() throws {
    let (bank, defaults) = makeBank()
    let before = CardKind.allCases.map { bank.cardBalance($0) }
    #expect(before.reduce(0, +) == bank.balance)
    try bank.move(10_000, from: .physical, to: .premium)
    #expect(bank.balance == 248_000)
    #expect(bank.cardBalance(.physical) == before[1] - 10_000)
    #expect(bank.cardBalance(.premium) == before[2] + 10_000)
    #expect(throws: BankError.self) { try bank.move(1, from: .wallet, to: .wallet) }
    #expect(throws: BankError.self) { try bank.move(999_999, from: .wallet, to: .physical) }
    bank.toggleCard(.premium)
    #expect(throws: BankError.self) { try bank.move(100, from: .physical, to: .premium) }
    let restored = Bank(defaults: defaults)
    #expect(restored.cardBalance(.physical) == before[1] - 10_000)
  }

  @Test func paymentsDebitTheChosenCard() throws {
    let (bank, _) = makeBank()
    let wallet = bank.cardBalance(.wallet)
    let premium = bank.cardBalance(.premium)
    _ = try bank.pay(try provider("tcell"), account: "931234567", amount: 1_000, card: .wallet)
    #expect(bank.cardBalance(.wallet) == wallet - 1_000)
    #expect(bank.cardBalance(.premium) == premium)
    #expect(CardKind.allCases.map { bank.cardBalance($0) }.reduce(0, +) == bank.balance)
    #expect(throws: BankError.self) {
      try bank.sendLocal(amount: wallet, recipient: .somon, key: "big", card: .wallet)
    }
    bank.toggleCard(.premium)
    #expect(throws: BankError.self) {
      try bank.pay(try provider("tcell"), account: "931234567", amount: 1, card: .premium)
    }
  }

  @Test func remoteModeRejectsPayments() throws {
    let (bank, _) = makeBank()
    bank.configure(profile: .komron, remote: true, address: "http://127.0.0.1:1")
    #expect(throws: BankError.self) { try bank.pay(try provider("gas"), account: "123456", amount: 100) }
  }
}

@MainActor struct AnalyticsTests {
  private func op(_ id: String, _ sender: String, _ recipient: String, _ amount: Int64, _ date: String)
    -> KNFinance.Operation
  {
    KNFinance.Operation(id: id, sender: sender, recipient: recipient, amount: amount, title: "Тест", date: date)
  }

  @Test func categoriesFollowCounterparty() {
    #expect(op("1", "komron", "somon", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .transfers)
    #expect(op("2", "komron", "shop", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .shopping)
    #expect(op("3", "shop", "komron", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .refund)
    #expect(op("4", "cash", "komron", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .income)
    #expect(op("5", "komron", "pay.power", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .utilities)
    #expect(op("6", "komron", "pay.tv", 1, "2026-12-01T00:00:00Z").category(for: .komron) == .entertainment)
  }

  @Test func monthlySpendIsGroupedAndSorted() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let month = try #require(ISO8601DateFormatter().date(from: "2026-12-15T00:00:00Z"))
    let spends = CategorySpend.month(
      [
        op("a", "komron", "pay.tcell", 1_000, "2026-12-02T10:00:00Z"),
        op("b", "komron", "pay.megafon", 500, "2026-12-03T10:00:00Z"),
        op("c", "komron", "somon", 4_000, "2026-12-04T10:00:00Z"),
        op("d", "somon", "komron", 9_000, "2026-12-05T10:00:00Z"),
        op("e", "komron", "shop", 7_000, "2026-11-30T23:59:00Z"),
      ], profile: .komron, month: month, calendar: calendar)
    #expect(spends.map(\.category) == [.transfers, .mobile])
    #expect(spends[1].amount == 1_500 && spends[1].count == 2)
  }

  @Test func currencyConversionUsesSpread() {
    let usd = CurrencyRate(code: "USD", name: "Доллар США", mid: 10)
    #expect(CurrencyRate.convert(100, from: .tjs, to: .tjs) == 100)
    #expect(abs(CurrencyRate.convert(100, from: usd, to: .tjs) - 994) < 0.001)
    #expect(abs(CurrencyRate.convert(1_006, from: .tjs, to: usd) - 100) < 0.001)
  }

  @Test func liveRatesAreParsedAndCached() throws {
    let json = Data(#"{"result":"success","base_code":"TJS","rates":{"TJS":1,"USD":0.1,"EUR":0.08,"RUB":8.0,"CNY":0.5}}"#.utf8)
    let mids = try RatesStore.parse(json)
    #expect(abs((mids["USD"] ?? 0) - 10) < 0.0001)
    #expect(abs((mids["RUB"] ?? 0) - 0.125) < 0.0001)
    #expect(throws: (any Error).self) { try RatesStore.parse(Data(#"{"result":"error","rates":{}}"#.utf8)) }
    let name = "rates-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    let store = RatesStore(defaults: defaults)
    #expect(store.source == .fallback && store.isStale)
    store.apply(mids, at: .now)
    store.apply(["USD": 10.2], at: .now)
    #expect(store.history["USD"] == [10, 10.2])
    let restored = RatesStore(defaults: defaults)
    #expect(restored.source == .cached && !restored.isStale)
    #expect(restored.rates.first { $0.code == "USD" }.map { abs($0.sell - 10.2 * 1.006) < 0.0001 } == true)
  }

  @Test func statementIsAValidPDF() throws {
    let ops = (0..<60).map { op("\($0)", "komron", $0 % 2 == 0 ? "somon" : "pay.tcell", Int64($0 + 1) * 100, "2026-12-01T10:00:00Z") }
    let url = try StatementPDF.render(ops, profile: .komron)
    let data = try Data(contentsOf: url)
    #expect(data.prefix(4) == Data("%PDF".utf8))
    #expect(data.count > 2_000)
  }
}

@MainActor struct FormattingTests {
  @Test func phoneIsGroupedForDisplay() {
    #expect(PaymentForm.groupPhone("931234567") == "93 123 45 67")
    #expect(PaymentForm.groupPhone("+992931234567") == "93 123 45 67")
    #expect(PaymentForm.groupPhone("9312") == "93 12")
  }

  @Test func providerCountIsPluralized() {
    #expect(providersCount(1) == "1 поставщик")
    #expect(providersCount(3) == "3 поставщика")
    #expect(providersCount(5) == "5 поставщиков")
    #expect(providersCount(11) == "11 поставщиков")
    #expect(providersCount(21) == "21 поставщик")
  }
}
