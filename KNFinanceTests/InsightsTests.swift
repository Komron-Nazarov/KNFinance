//
//  InsightsTests.swift
//  KNFinanceTests
//

import Foundation
import Testing

@testable import KNFinance

@MainActor struct InsightsTests {
  private func op(_ amount: Int64, sender: Profile = .komron, date: String = "2026-12-10T10:00:00Z")
    -> KNFinance.Operation
  {
    KNFinance.Operation(id: UUID().uuidString, sender: sender.rawValue, recipient: "shop",
                        amount: amount, title: "Тест", date: date)
  }

  @Test func roundUpCollectsChange() {
    let ops = [op(1250), op(3000), op(999), op(500, sender: .somon)]
    // 12,50 → 20 (7,50); 30 → 30 (0); 9,99 → 10 (0,01). Чужая трата не считается.
    #expect(Insights.roundUp(ops, profile: .komron, step: 1000) == 751)
    #expect(Insights.roundUp(ops, profile: .komron, step: 100) == 50 + 1)
  }

  @Test func splitKeepsEveryDiram() {
    let shares = Insights.split(10_000, people: 3)
    #expect(shares == [3334, 3333, 3333])
    #expect(shares.reduce(0, +) == 10_000)
    #expect(Insights.split(0, people: 3).isEmpty)
    #expect(Insights.split(100, people: 0).isEmpty)
  }

  @Test func forecastExtrapolatesCurrentPace() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let now = try #require(ISO8601DateFormatter().date(from: "2026-12-10T12:00:00Z"))
    let ops = [op(5000, date: "2026-12-02T10:00:00Z"), op(5000, date: "2026-12-09T10:00:00Z"),
               op(9999, date: "2026-11-20T10:00:00Z")]
    let forecast = Insights.forecast(ops, profile: .komron, now: now, calendar: calendar)
    #expect(forecast.spent == 10_000)
    #expect(forecast.perDay == 1000)
    #expect(forecast.projected == 10_000 + 1000 * 21)
  }
}

@MainActor struct PhoneTransferTests {
  @Test func phoneNumberFormats() {
    #expect(PhoneNumber("901234567")?.display == "+992 90 123 45 67")
    #expect(PhoneNumber("+992 (90) 123-45-67")?.digits == "992901234567")
    #expect(PhoneNumber("(555) 564-8583")?.digits == "5555648583")
    #expect(PhoneNumber("1 555 564 8583")?.display == "+1 (555) 564-8583")
    #expect(PhoneNumber("12") == nil)
  }

  @Test func weekdaysGroupSpending() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let month = try #require(ISO8601DateFormatter().date(from: "2026-12-10T12:00:00Z"))
    // 7 декабря 2026 — понедельник, 13-е — воскресенье.
    let ops = [
      KNFinance.Operation(id: "a", sender: "komron", recipient: "x", amount: 100, title: "", date: "2026-12-07T10:00:00Z"),
      KNFinance.Operation(id: "b", sender: "komron", recipient: "x", amount: 50, title: "", date: "2026-12-13T10:00:00Z"),
      KNFinance.Operation(id: "c", sender: "somon", recipient: "komron", amount: 70, title: "", date: "2026-12-08T10:00:00Z"),
    ]
    let days = CategorySpend.weekdays(ops, profile: .komron, month: month, calendar: calendar)
    #expect(days == [100, 0, 0, 0, 0, 0, 50])
  }
}

@MainActor struct SupportAndMethodTests {
  @Test func botFindsTopicByKeywords() {
    #expect(SupportBot.reply(to: "Где поменять лимит?") == SupportBot.topics.first { $0.id == "limit" }?.answer)
    #expect(SupportBot.reply(to: "Какой курс доллара") == SupportBot.topics.first { $0.id == "rates" }?.answer)
    #expect(SupportBot.reply(to: "привет") == nil)
  }

  @Test func operationShowsPaymentMethod() {
    let byCard = KNFinance.Operation(id: "1", sender: "komron", recipient: "shop", amount: 100, title: "",
                                     date: "2026-12-07T10:00:00Z", card: "physical")
    #expect(byCard.method(for: .komron) == "Карта Основная •• 1740")
    let byPhone = KNFinance.Operation(id: "2", sender: "komron", recipient: "phone:992901234567", amount: 100,
                                      title: "Али", date: "2026-12-07T10:00:00Z", detail: "+992 90 123 45 67")
    #expect(byPhone.method(for: .komron) == "По номеру +992 90 123 45 67")
    #expect(byPhone.category(for: .komron) == .transfers)
    let incoming = KNFinance.Operation(id: "3", sender: "somon", recipient: "komron", amount: 100, title: "",
                                       date: "2026-12-07T10:00:00Z")
    #expect(incoming.method(for: .komron) == "На счёт")
  }
}

@MainActor struct ShowcaseTests {
  @Test func showcaseIsRichAndConsistent() throws {
    let now = try #require(ISO8601DateFormatter().date(from: "2026-12-19T17:00:00Z"))
    let ops = Showcase.operations(now: now)
    #expect(ops.count > 200)
    #expect(Set(ops.map(\.id)).count == ops.count)
    #expect(ops.allSatisfy { $0.time <= now })
    let categories = Set(ops.map { $0.category(for: .komron) })
    #expect(categories.isSuperset(of: [.shopping, .mobile, .internet, .utilities, .transfers, .income]))
    #expect(ops.contains { $0.recipient.hasPrefix("phone:") })
  }

  @Test func showcaseKeepsEveryCardPositive() {
    for profile in Profile.allCases {
      let name = "showcase-\(UUID().uuidString)"
      let defaults = UserDefaults(suiteName: name)!
      defaults.set(profile.rawValue, forKey: "bank.profile")
      let bank = Bank(defaults: defaults, showcase: true)
      #expect(bank.history.count > 50)
      #expect(bank.balance > 0)
      for card in CardKind.allCases { #expect(bank.cardBalance(card) > 0, "\(profile) \(card)") }
      defaults.removePersistentDomain(forName: name)
    }
  }
}
