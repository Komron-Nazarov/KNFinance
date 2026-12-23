//
//  TransferRulesTests.swift
//  KNFinanceTests
//
//  Перевод по номеру, карта зачисления и разбор вставленных сумм.
//

import Foundation
import Testing

@testable import KNFinance

@MainActor struct TransferRulesTests {
  private func withBank(_ body: (Bank) throws -> Void) throws {
    let name = "rules-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try body(Bank(defaults: defaults))
  }

  @Test func incomingTransferCreditsMainCard() throws {
    try withBank { bank in
      let address = bank.address
      bank.configure(profile: .somon, remote: false, address: address)
      let before = Dictionary(uniqueKeysWithValues: CardKind.allCases.map { ($0, bank.cardBalance($0)) })
      bank.configure(profile: .komron, remote: false, address: address)
      let premium = bank.cardBalance(.premium)
      _ = try bank.sendLocal(amount: 1_000, recipient: .somon, key: "t", card: .premium)
      #expect(bank.cardBalance(.premium) == premium - 1_000)
      bank.configure(profile: .somon, remote: false, address: address)
      #expect(bank.cardBalance(.physical) == (before[.physical] ?? 0) + 1_000)
      #expect(bank.cardBalance(.premium) == before[.premium])
    }
  }

  @Test func oldTransferKeepsItsCard() throws {
    let old = Data(
      #"{"id":"a","sender":"komron","recipient":"somon","amount":100,"title":"","date":"2026-12-07T10:00:00Z","card":"\#(CardKind.premium.rawValue)"}"#.utf8)
    let op = try JSONDecoder().decode(KNFinance.Operation.self, from: old)
    #expect(op.card(for: .somon) == CardKind.premium.rawValue)
  }

  @Test func phoneTransferDebitsOnceAndRespectsLimit() throws {
    try withBank { bank in
      let balance = bank.balance
      let op = try bank.sendToPhone(amount: 2_000, phone: "931234567", card: .physical, key: "p")
      #expect(try bank.sendToPhone(amount: 2_000, phone: "931234567", card: .physical, key: "p") == op)
      #expect(bank.balance == balance - 2_000)
      bank.setDailyLimit(2_500)
      #expect(throws: BankError.self) {
        try bank.sendToPhone(amount: 1_000, phone: "931234567", card: .physical, key: "q")
      }
      #expect(throws: BankError.self) { try bank.sendToPhone(amount: 100, phone: "12", key: "r") }
      #expect(bank.balance == balance - 2_000)
    }
  }

  @Test func pastedAmountWithSpaces() {
    #expect(LedgerEntry.parseAmount("1 000") == 100_000)
    #expect(LedgerEntry.parseAmount("1\u{00A0}250,50") == 125_050)
  }
}
