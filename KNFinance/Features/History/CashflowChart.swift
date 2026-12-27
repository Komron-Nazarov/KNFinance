//
//  CashflowChart.swift
//  KNFinance
//

import Charts
import Foundation
import SwiftUI

/// Сумма поступлений и списаний за один день.
struct DailyFlow: Identifiable, Equatable {
  let day: Date
  var incoming: Int64 = 0
  var outgoing: Int64 = 0
  var id: Date { day }

  /// Собирает операции по дням за последние `days` суток, включая пустые дни.
  static func aggregate(
    _ operations: [Operation], for profile: Profile, days: Int = 7,
    now: Date = .now, calendar: Calendar = .current
  ) -> [DailyFlow] {
    let today = calendar.startOfDay(for: now)
    var flows = (0..<max(1, days)).reversed().compactMap { offset in
      calendar.date(byAdding: .day, value: -offset, to: today).map { DailyFlow(day: $0) }
    }
    let index = Dictionary(uniqueKeysWithValues: flows.enumerated().map { ($1.day, $0) })
    for op in operations {
      guard let position = index[calendar.startOfDay(for: op.time)] else { continue }
      if op.recipient == profile.rawValue {
        flows[position].incoming += op.amount
      } else if op.sender == profile.rawValue {
        flows[position].outgoing += op.amount
      }
    }
    return flows
  }
}

/// Столбчатая диаграмма движения средств за неделю.
struct CashflowChart: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let flows: [DailyFlow]
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var shown = false
  @State private var selected: Date?

  private var selection: DailyFlow? {
    guard let selected else { return nil }
    return flows.first { Calendar.current.isDate($0.day, inSameDayAs: selected) }
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        Text(selection.map { $0.day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "ru_RU"))) } ?? "За 7 дней")
          .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
        Spacer()
        let flow = selection
        let incoming = flow?.incoming ?? flows.reduce(0) { $0 + $1.incoming }
        let outgoing = flow?.outgoing ?? flows.reduce(0) { $0 + $1.outgoing }
        Text((hidesAmounts ? "" : "+") + money(incoming, hidden: hidesAmounts)).foregroundStyle(Ink.positiveText)
        Text((hidesAmounts ? "" : "−") + money(outgoing, hidden: hidesAmounts)).foregroundStyle(Color.primary)
      }
      .font(.caption.weight(.semibold)).monospacedDigit()
      .contentTransition(.numericText())

      Chart {
        ForEach(flows) { flow in
          BarMark(
            x: .value("День", flow.day, unit: .day),
            y: .value("Сумма", shown ? Double(flow.incoming) / 100 : 0)
          )
          .foregroundStyle(by: .value("Направление", "Входящие"))
          .position(by: .value("Направление", "Входящие"))
          .cornerRadius(4)
          BarMark(
            x: .value("День", flow.day, unit: .day),
            y: .value("Сумма", shown ? Double(flow.outgoing) / 100 : 0)
          )
          .foregroundStyle(by: .value("Направление", "Исходящие"))
          .position(by: .value("Направление", "Исходящие"))
          .cornerRadius(4)
        }
        if let selection {
          RuleMark(x: .value("День", selection.day, unit: .day))
            .foregroundStyle(.secondary.opacity(0.25))
            .zIndex(-1)
        }
      }
      .chartForegroundStyleScale(["Входящие": Ink.positive, "Исходящие": Ink.spending])
      .chartLegend(.hidden)
      .chartXSelection(value: $selected)
      .chartXAxis {
        AxisMarks(values: .stride(by: .day)) {
          AxisValueLabel(format: .dateTime.weekday(.narrow).locale(Locale(identifier: "ru_RU")), centered: true)
        }
      }
      .chartYAxis {
        AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) {
          AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3]))
          AxisValueLabel()
        }
      }
      .frame(height: 150)
      .accessibilityIdentifier("cashflowChart")
    }
    .sensoryFeedback(.selection, trigger: selection?.day)
    .onAppear {
      if reduce { shown = true } else { withAnimation(.spring(duration: 0.5).delay(0.05)) { shown = true } }
    }
  }
}
