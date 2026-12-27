//
//  LegalTests.swift
//  KNFinanceTests
//
//  Документы, согласие, удаление данных и контраст текста.
//

import Foundation
import SwiftUI
import Testing

@testable import KNFinance

@MainActor struct LegalTests {
  private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let name = "legal-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    try body(defaults)
  }

  @Test(arguments: LegalDocument.allCases)
  func documentsAreFilled(_ document: LegalDocument) {
    #expect(!document.sections.isEmpty)
    #expect(document.sections.allSatisfy { !$0.title.isEmpty && !$0.text.isEmpty })
    #expect(Set(document.sections.map(\.id)).count == document.sections.count)
  }

  @Test func consentIsAskedOncePerVersion() throws {
    try withDefaults { defaults in
      #expect(!LegalConsent.isGiven(in: defaults))
      LegalConsent.give(in: defaults)
      #expect(LegalConsent.isGiven(in: defaults))
      defaults.set("2020-01-01", forKey: "legal.accepted")
      #expect(!LegalConsent.isGiven(in: defaults))
    }
  }

  @Test func eraseReturnsToFirstLaunch() throws {
    try withDefaults { defaults in
      let clean = Bank(defaults: defaults).entries
      let bank = Bank(defaults: defaults)
      _ = try bank.sendLocal(amount: 1_000, recipient: .somon, key: "mine")
      try bank.move(500, from: .physical, to: .premium)
      bank.setDailyLimit(50_000)
      bank.toggleCard(.wallet)
      bank.saveTemplate(PaymentTemplate(providerID: "tcell", account: "931234567", amount: 100, name: "Tcell"))
      LegalConsent.give(in: defaults)
      let extra = ["goal.v1.komron", "ledger.v1", "card.komron.wallet.online", "home.hideBalance", "rates.cache"]
      for key in extra { defaults.set(Data([1]), forKey: key) }
      bank.configure(profile: .somon, remote: false, address: "http://demo.test")

      #expect(bank.eraseAll())
      for state in [bank, Bank(defaults: defaults)] {
        #expect(state.entries == clean && state.ready)
        #expect(state.profile == .komron && !state.remote && state.address == "http://127.0.0.1:18765")
        #expect(state.moves.isEmpty && state.templates.isEmpty)
        #expect(state.dailyLimit == nil && !state.isLocked(.wallet))
      }
      for key in extra { #expect(defaults.object(forKey: key) == nil) }
      #expect(!LegalConsent.isGiven(in: defaults))
    }
  }

  @Test func eraseWaitsForUnfinishedTransfer() throws {
    try withDefaults { defaults in
      let base = try #require(URL(string: "http://demo.test"))
      let body = RequestBody(id: "wait", sender: .komron, recipient: .somon, amount: 100)
      defaults.set(try JSONEncoder().encode(PendingTransfer(base: base, body: body)), forKey: "bank.pending")
      let bank = Bank(defaults: defaults)
      #expect(!bank.eraseAll())
      #expect(bank.pending != nil && defaults.data(forKey: "bank.pending") != nil)
    }
  }

  @Test func resetRemovesPIN() throws {
    try withDefaults { defaults in
      let store = MemoryStore()
      let lock = AppLock(defaults: defaults, store: store)
      lock.enable(pin: "2580", biometrics: false)
      lock.autoLockAfter = 300
      lock.reset()
      #expect(!lock.isEnabled && !lock.isLocked && lock.autoLockAfter == AppLock.defaultAutoLock)
      #expect(store.data(for: "pin.record") == nil)
    }
  }

  @Test(arguments: [ColorScheme.light, .dark])
  func textContrastIsAtLeast4_5(_ scheme: ColorScheme) {
    var environment = EnvironmentValues()
    environment.colorScheme = scheme
    func luminance(_ color: Color) -> Float {
      let c = color.resolve(in: environment)
      return 0.2126 * c.linearRed + 0.7152 * c.linearGreen + 0.0722 * c.linearBlue
    }
    for text in [Ink.secondary, Ink.redText, Ink.warning, Ink.positiveText] {
      for surface in [Ink.background, Ink.surface, Ink.raised] {
        let pair = [luminance(text), luminance(surface)].sorted()
        #expect((pair[1] + 0.05) / (pair[0] + 0.05) >= 4.5)
      }
    }
  }
}
