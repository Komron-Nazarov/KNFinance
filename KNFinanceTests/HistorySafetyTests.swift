//
//  HistorySafetyTests.swift
//  KNFinanceTests
//
//  Демо-данные не должны стирать сохранённую историю.
//

import Foundation
import Testing

@testable import KNFinance

@MainActor struct HistorySafetyTests {
  private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let name = "history-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try body(defaults)
  }

  @Test func showcaseKeepsSavedHistory() throws {
    try withDefaults { defaults in
      let bank = Bank(defaults: defaults)
      let op = try bank.sendLocal(amount: 1_000, recipient: .somon, key: "mine")
      let relaunched = Bank(defaults: defaults, showcase: true)
      #expect(relaunched.entries == bank.entries)
      #expect(relaunched.entries.contains(op) && !relaunched.showsShowcase)
    }
  }

  @Test func showcaseFillsEmptyInstallAndSurvivesRelaunch() throws {
    try withDefaults { defaults in
      let first = Bank(defaults: defaults, showcase: true)
      #expect(first.showsShowcase)
      _ = try first.sendLocal(amount: 100, recipient: .somon, key: "mine")
      #expect(Bank(defaults: defaults, showcase: true).entries == first.entries)
    }
  }

  @Test func replacingHistoryResetsCardMovesOfBothProfiles() throws {
    try withDefaults { defaults in
      let bank = Bank(defaults: defaults)
      let clean = CardKind.allCases.map { bank.cardBalance($0) }
      try bank.move(1_000, from: .physical, to: .premium)
      bank.configure(profile: .somon, remote: false, address: bank.address)
      bank.loadShowcase()
      #expect(bank.showsShowcase)
      bank.clearShowcase()
      #expect(!bank.showsShowcase)
      bank.configure(profile: .komron, remote: false, address: bank.address)
      #expect(bank.moves.isEmpty)
      #expect(CardKind.allCases.map { bank.cardBalance($0) } == clean)
    }
  }
}
