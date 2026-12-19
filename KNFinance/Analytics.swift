//
//  Analytics.swift
//  KNFinance
//
//  Аналитика расходов по категориям.
//

import Charts
import SwiftUI

/// Экран аналитики: кольцевая диаграмма трат и разбивка по категориям за месяц.
struct AnalyticsView: View {
  let bank: Bank
  @State private var month = Date.now
  @State private var selectedValue: Double?
  @Environment(\.accessibilityReduceMotion) private var reduce

  private var spends: [CategorySpend] {
    CategorySpend.month(bank.history, profile: bank.profile, month: month)
  }
  private var total: Int64 { spends.reduce(0) { $0 + $1.amount } }
  private var income: Int64 {
    guard let interval = Calendar.current.dateInterval(of: .month, for: month) else { return 0 }
    return bank.history.filter { $0.recipient == bank.profile.rawValue && interval.contains($0.time) }
      .reduce(0) { $0 + $1.amount }
  }
  /// Категория под пальцем на диаграмме.
  private var selected: CategorySpend? {
    guard let selectedValue else { return nil }
    var running = 0.0
    for spend in spends {
      running += Double(spend.amount)
      if selectedValue <= running { return spend }
    }
    return nil
  }
  private var isCurrentMonth: Bool { Calendar.current.isDate(month, equalTo: .now, toGranularity: .month) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        monthSwitcher
        donut.bankEntrance()
        HStack(spacing: 10) {
          totalTile("Поступления", income, tint: .green, symbol: "arrow.down.left")
          totalTile("Расходы", total, tint: Ink.red, symbol: "arrow.up.right")
        }.bankEntrance(delay: 0.08)
        if !spends.isEmpty {
          Text("Категории").font(.title3.bold())
          VStack(spacing: 0) {
            ForEach(Array(spends.enumerated()), id: \.element.id) { index, spend in
              row(spend)
              if index < spends.count - 1 { Divider().padding(.leading, 62) }
            }
          }
          .padding(.vertical, 4)
          .background(Ink.surface, in: .rect(cornerRadius: 20, style: .continuous))
          .bankEntrance(delay: 0.14)
        }
      }
      .padding(20).padding(.bottom, 56)
    }
    .background(Ink.background)
    .navigationTitle("Аналитика")
    .navigationBarTitleDisplayMode(.inline)
    .sensoryFeedback(.selection, trigger: selected?.category)
  }

  private var monthSwitcher: some View {
    HStack {
      Button { shift(-1) } label: { Image(systemName: "chevron.left").frame(width: 40, height: 40) }
        .accessibilityLabel("Предыдущий месяц")
      Spacer()
      Text(month.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "ru_RU"))).capitalized)
        .font(.headline).contentTransition(.numericText())
      Spacer()
      Button { shift(1) } label: { Image(systemName: "chevron.right").frame(width: 40, height: 40) }
        .disabled(isCurrentMonth).accessibilityLabel("Следующий месяц")
    }
    .buttonStyle(.plain)
    .padding(.horizontal, 6)
    .background(Ink.surface, in: Capsule())
  }

  private func shift(_ months: Int) {
    guard let next = Calendar.current.date(byAdding: .month, value: months, to: month) else { return }
    withAnimation(reduce ? nil : .snappy) { month = next; selectedValue = nil }
  }

  private var donut: some View {
    ZStack {
      Chart(spends) { spend in
        SectorMark(
          angle: .value("Сумма", Double(spend.amount)),
          innerRadius: .ratio(0.68),
          outerRadius: .ratio(selected?.category == spend.category ? 1 : 0.92),
          angularInset: 2
        )
        .cornerRadius(6)
        .foregroundStyle(spend.category.tint.gradient)
        .opacity(selected == nil || selected?.category == spend.category ? 1 : 0.35)
      }
      .chartAngleSelection(value: $selectedValue)
      .chartLegend(.hidden)
      .opacity(spends.isEmpty ? 0 : 1)
      if spends.isEmpty {
        Circle().stroke(Color.primary.opacity(0.08), lineWidth: 34).padding(17)
      }
      VStack(spacing: 4) {
        Text(selected?.category.title ?? "Расходы").font(.subheadline).foregroundStyle(.secondary)
        Text(money(selected?.amount ?? total))
          .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
          .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
        if let selected, total > 0 {
          Text("\(Int((Double(selected.amount) / Double(total) * 100).rounded()))% · \(selected.count) опер.")
            .font(.caption).foregroundStyle(.secondary)
        } else if spends.isEmpty {
          Text("Трат пока нет").font(.caption).foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: 160)
      .animation(reduce ? nil : .snappy, value: selected?.category)
    }
    .frame(height: 260)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("analytics.donut")
  }

  private func totalTile(_ title: String, _ value: Int64, tint: Color, symbol: String) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Image(systemName: symbol).font(.system(size: 14, weight: .bold)).foregroundStyle(tint)
        .frame(width: 30, height: 30).background(tint.opacity(0.14), in: Circle())
      Text(title).font(.caption).foregroundStyle(.secondary)
      Text(money(value)).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
    }
    .padding(14).frame(maxWidth: .infinity, alignment: .leading)
    .background(Ink.surface, in: .rect(cornerRadius: 18, style: .continuous))
  }

  private func row(_ spend: CategorySpend) -> some View {
    let share = total > 0 ? Double(spend.amount) / Double(total) : 0
    return HStack(spacing: 12) {
      Image(systemName: spend.category.symbol).font(.system(size: 15, weight: .semibold))
        .foregroundStyle(.white).frame(width: 36, height: 36)
        .background(spend.category.tint.gradient, in: .rect(cornerRadius: 11, style: .continuous))
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Text(spend.category.title).font(.subheadline.weight(.semibold))
          Spacer()
          Text(money(spend.amount)).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
        GeometryReader { proxy in
          Capsule().fill(Color.primary.opacity(0.07))
            .overlay(alignment: .leading) {
              Capsule().fill(spend.category.tint).frame(width: proxy.size.width * share)
            }
        }.frame(height: 5)
      }
    }
    .padding(.horizontal, 14).padding(.vertical, 10)
    .accessibilityElement(children: .combine)
  }
}

/// Карточка «Траты за месяц» на главной.
struct SpendingSummaryCard: View {
  let bank: Bank

  var body: some View {
    let spends = CategorySpend.month(bank.history, profile: bank.profile, month: .now)
    let total = spends.reduce(0) { $0 + $1.amount }
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        VStack(alignment: .leading, spacing: 2) {
          Text("Траты за \(Date.now.formatted(.dateTime.month(.wide).locale(Locale(identifier: "ru_RU"))))").font(.caption)
            .foregroundStyle(.secondary)
          if total == 0 {
            Text("Пока без трат").font(.title3.weight(.bold))
          } else {
            Text(money(total)).font(.title3.weight(.bold)).monospacedDigit()
          }
        }
        Spacer()
        Image(systemName: "chart.pie.fill").font(.title3).foregroundStyle(Ink.red)
      }
      GeometryReader { proxy in
        HStack(spacing: 3) {
          if total == 0 {
            Capsule().fill(Color.primary.opacity(0.08))
          } else {
            ForEach(spends) { spend in
              Capsule().fill(spend.category.tint)
                .frame(width: max(6, (proxy.size.width - CGFloat(spends.count - 1) * 3)
                  * CGFloat(spend.amount) / CGFloat(total)))
            }
          }
        }
      }.frame(height: 8)
      HStack(spacing: 12) {
        ForEach(spends.prefix(3)) { spend in
          HStack(spacing: 5) {
            Circle().fill(spend.category.tint).frame(width: 7, height: 7)
            Text(spend.category.title).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
          }
        }
      }
    }
    .padding(16)
    .background(Ink.surface, in: .rect(cornerRadius: 20, style: .continuous))
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("home.spending")
  }
}
