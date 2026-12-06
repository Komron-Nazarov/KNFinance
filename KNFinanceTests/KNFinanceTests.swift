//
//  KNFinanceTests.swift
//  KNFinanceTests
//
//  Created by Komron Nazarov on 29/11/26.
//

import Foundation
import Testing
import UIKit

@testable import KNFinance

@MainActor struct KNFinanceTests {
  @Test func qrRoundTrip() throws {
    for amount: Int64? in [nil, 1, 12000] {
      let code = PaymentQR(recipient: .somon, amount: amount)
      let image = try #require(code.image()?.pngData())
      let text = try PaymentQR.readImage(image)
      let parsed = try PaymentQR(reading: text, sender: .komron)
      #expect(parsed.amount == amount && parsed.recipient == .somon)
      #expect(throws: BankError.self) { try PaymentQR(reading: text, sender: .somon) }
    }
    for invalid in [
      "https://example.com", "knfinance://pay/somon?dirams=-5",
      "knfinance://pay/somon?dirams=3&dirams=4",
    ] {
      #expect(throws: BankError.self) { try PaymentQR(reading: invalid, sender: .komron) }
    }
  }
  @Test func parsing() {
    for s in ["", "0", "-1", "1.222", "1234567890123", "2e3"] {
      #expect(LedgerEntry.parseAmount(s) == nil)
    }
    #expect(LedgerEntry.parseAmount("0,01") == 1)
    #expect(LedgerEntry.parseAmount("12,50") == 1250)
    #expect(LedgerEntry.parseAmount("12.50") == 1250)
  }
  @Test func localTransferAndRelaunch() throws {
    let name = UUID().uuidString
    let d = UserDefaults(suiteName: name)!
    defer { d.removePersistentDomain(forName: name) }
    let legacy = Data(
      #"[{"id":"2A840F7A-A391-488A-B8BE-70996E39DFEB","date":0,"note":"Архив","dirams":-42}]"#.utf8)
    d.set(legacy, forKey: "ledger.v1")
    let bank = Bank(defaults: d)
    #expect(bank.balance == 248000)
    bank.toggleCard(.wallet)
    #expect(!bank.isLocked(.physical) && !bank.isLocked(.premium))
    let first = try bank.sendLocal(amount: 12000, recipient: .somon, key: "test")
    #expect(try bank.sendLocal(amount: 12000, recipient: .somon, key: "test") == first)
    #expect(throws: BankError.self) {
      try bank.sendLocal(amount: 1, recipient: .somon, key: "test")
    }
    #expect(throws: BankError.self) {
      try bank.sendLocal(amount: 300000, recipient: .somon, key: "over")
    }
    let restored = Bank(defaults: d)
    #expect(restored.isLocked(.wallet) && restored.balance == 236000)
    restored.profile = .somon
    #expect(restored.balance == 65000 && restored.history.contains(first))
    #expect(
      try JSONDecoder().decode([LedgerEntry].self, from: d.data(forKey: "ledger.v1")!).first?.dirams
        == -42)
  }
}
