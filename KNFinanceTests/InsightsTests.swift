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
