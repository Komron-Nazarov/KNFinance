//
//  CashflowTests.swift
//  KNFinanceTests
//

import Foundation
import Testing

@testable import KNFinance

@MainActor struct CashflowTests {
  private func op(_ id: String, _ sender: String, _ recipient: String, _ amount: Int64, _ date: String)
    -> KNFinance.Operation
  {
    KNFinance.Operation(id: id, sender: sender, recipient: recipient, amount: amount, title: "Тест", date: date)
  }

  @Test func aggregatesByDayIncludingEmptyDays() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
    let now = try #require(ISO8601DateFormatter().date(from: "2026-12-10T12:00:00Z"))
    let flows = DailyFlow.aggregate(
      [
        op("a", "cash", "komron", 10_000, "2026-12-10T08:00:00Z"),
        op("b", "komron", "somon", 2_500, "2026-12-10T09:00:00Z"),
        op("c", "komron", "somon", 1_000, "2026-12-08T09:00:00Z"),
        op("d", "somon", "cash", 9_999, "2026-12-09T09:00:00Z"),
        op("e", "cash", "komron", 7_777, "2026-11-01T09:00:00Z"),
      ], for: .komron, days: 7, now: now, calendar: calendar)
    #expect(flows.count == 7)
    #expect(flows.map(\.day) == flows.map(\.day).sorted())
    let last = try #require(flows.last)
    #expect(last.incoming == 10_000 && last.outgoing == 2_500)
    #expect(flows[4].outgoing == 1_000)
    #expect(flows[5] == DailyFlow(day: flows[5].day))
    #expect(flows.reduce(0) { $0 + $1.incoming } == 10_000)
  }
}
