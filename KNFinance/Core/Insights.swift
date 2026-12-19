//
//  Insights.swift
//  KNFinance
//
//  Расчёты для «фишек»: копилка с округлением, прогноз трат и деление счёта.
//

import Foundation

enum Insights {
  /// Копилка: каждая покупка округляется вверх до `step`, разница откладывается.
  /// Суммы в дирамах (1 сомони = 100).
  static func roundUp(_ operations: [Operation], profile: Profile, step: Int64 = 1000) -> Int64 {
    operations.reduce(0) { total, op in
      guard op.sender == profile.rawValue, op.amount > 0 else { return total }
      let rest = op.amount % step
      return total + (rest == 0 ? 0 : step - rest)
    }
  }

  struct Forecast: Equatable {
    /// Потрачено с начала месяца.
    let spent: Int64
    /// Ожидаемые траты к концу месяца при текущем темпе.
    let projected: Int64
    /// Доля прошедшего месяца, 0…1.
    let progress: Double
    /// Средние траты в день.
    let perDay: Int64
  }

  /// Прогноз трат до конца месяца по текущему темпу.
  static func forecast(
    _ operations: [Operation], profile: Profile, now: Date = .now, calendar: Calendar = .current
  ) -> Forecast {
    guard let interval = calendar.dateInterval(of: .month, for: now),
          let days = calendar.range(of: .day, in: .month, for: now)?.count
    else { return Forecast(spent: 0, projected: 0, progress: 0, perDay: 0) }
    let spent = operations
      .filter { $0.sender == profile.rawValue && interval.contains($0.time) && $0.time <= now }
      .reduce(0) { $0 + $1.amount }
    let elapsed = max(1, calendar.component(.day, from: now))
    let perDay = spent / Int64(elapsed)
    return Forecast(spent: spent, projected: spent + perDay * Int64(days - elapsed),
                    progress: Double(elapsed) / Double(days), perDay: perDay)
  }

  /// Делит сумму на `people` долей; остаток в дирамах достаётся первым долям.
  static func split(_ total: Int64, people: Int) -> [Int64] {
    guard people > 0, total > 0 else { return [] }
    let base = total / Int64(people)
    let rest = Int(total % Int64(people))
    return (0..<people).map { base + ($0 < rest ? 1 : 0) }
  }
}

extension Notification.Name {
  /// Устройство встряхнули (в симуляторе: Device → Shake).
  static let deviceShaken = Notification.Name("KNFinance.deviceShaken")
}
