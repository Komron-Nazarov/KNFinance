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
  @State private var selectedCategory: SpendCategory?
  @State private var mode = 0
  @State private var replay = 0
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
  /// Выбранная категория на диаграмме.
  private var selected: CategorySpend? {
    spends.first { $0.category == selectedCategory }
  }
  private var isCurrentMonth: Bool { Calendar.current.isDate(month, equalTo: .now, toGranularity: .month) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        monthSwitcher
        donut.bankEntrance()
        HStack(spacing: 10) {
          totalTile("Поступления", income, tint: Ink.positive, symbol: "arrow.down.left")
          totalTile("Расходы", total, tint: Ink.red, symbol: "arrow.up.right")
        }.bankEntrance(delay: 0.08)
        if !spends.isEmpty {
          Text("Категории").font(.title3.bold())
          VStack(spacing: 0) {
            ForEach(Array(spends.enumerated()), id: \.element.id) { index, spend in
              Button {
                withAnimation(reduce ? nil : .snappy) {
                  mode = 0
                  selectedCategory = selectedCategory == spend.category ? nil : spend.category
                }
              } label: { row(spend) }
              .buttonStyle(.plain)
              if index < spends.count - 1 { Divider().padding(.leading, 62) }
            }
          }
          .padding(.vertical, 4)
          .card(20)
          .bankEntrance(delay: 0.14)
        }
      }
      .padding(20).padding(.bottom, 56)
    }
    .background(Ink.background)
    .navigationTitle("Аналитика")
    .navigationBarTitleDisplayMode(.inline)
    .sensoryFeedback(.selection, trigger: selectedCategory)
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
    withAnimation(reduce ? nil : .snappy) { month = next; selectedCategory = nil }
    replay += 1
  }

  private var donut: some View {
    VStack(spacing: 14) {
      Picker("Вид диаграммы", selection: $mode.animation(reduce ? nil : .snappy(duration: 0.4))) {
        Text("3D-кольцо").tag(0)
        Text("По дням недели").tag(1)
      }
      .pickerStyle(.segmented)
      ZStack {
        if mode == 0 {
          Pie3DChart(spends: spends, selected: $selectedCategory.animation(reduce ? nil : .snappy),
                     replay: replay)
            .transition(.flip3D(reduce: reduce))
        } else {
          Towers3DChart(values: CategorySpend.weekdays(bank.history, profile: bank.profile, month: month),
                        replay: replay)
            .transition(.flip3D(reduce: reduce))
        }
      }
      .frame(height: 250)
      VStack(spacing: 4) {
        Text(mode == 1 ? "Траты по дням недели" : selected?.category.title ?? "Все расходы")
          .font(.subheadline).foregroundStyle(.secondary)
        Text(money(mode == 1 ? total : selected?.amount ?? total))
          .font(.system(.title, design: .rounded, weight: .bold)).monospacedDigit()
          .contentTransition(.numericText()).lineLimit(1).minimumScaleFactor(0.6)
        if mode == 0, let selected, total > 0 {
          Text("\(Int((Double(selected.amount) / Double(total) * 100).rounded()))% · \(selected.count) опер.")
            .font(.caption).foregroundStyle(.secondary)
        } else if spends.isEmpty {
          Text("Трат пока нет").font(.caption).foregroundStyle(.secondary)
        } else {
          Text(mode == 0 ? "Коснитесь кольца или категории · вращайте пальцем" : "Вращайте пальцем")
            .font(.caption).foregroundStyle(.tertiary)
        }
      }
      .animation(reduce ? nil : .snappy, value: selectedCategory)
    }
    .padding(16)
    .card(26)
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
    .card(18)
  }

  private func row(_ spend: CategorySpend) -> some View {
    let share = total > 0 ? Double(spend.amount) / Double(total) : 0
    let chosen = selectedCategory == spend.category
    return HStack(spacing: 12) {
      Image(systemName: spend.category.symbol).font(.system(size: 15, weight: .semibold))
        .foregroundStyle(.white).frame(width: 36, height: 36)
        .background(LinearGradient(colors: spend.category.tone, startPoint: .bottomLeading, endPoint: .topTrailing),
                    in: .rect(cornerRadius: 11, style: .continuous))
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Text(spend.category.title).font(.subheadline.weight(.semibold))
          Spacer()
          Text(money(spend.amount)).font(.subheadline.weight(.semibold)).monospacedDigit()
        }
        GeometryReader { proxy in
          Capsule().fill(Color.primary.opacity(0.07))
            .overlay(alignment: .leading) {
              Capsule().fill(LinearGradient(colors: spend.category.tone, startPoint: .leading, endPoint: .trailing))
                .frame(width: proxy.size.width * share)
            }
        }.frame(height: 5)
      }
    }
    .padding(.horizontal, 14).padding(.vertical, 10)
    .background(chosen ? spend.category.tint.opacity(0.08) : .clear)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
    .accessibilityAddTraits(chosen ? .isSelected : [])
  }
}

private struct Flip3D: ViewModifier {
  let angle: Double
  func body(content: Content) -> some View {
    content
      .rotation3DEffect(.degrees(angle), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
      .opacity(abs(angle) > 60 ? 0 : 1)
  }
}

extension AnyTransition {
  /// Переворот диаграммы вокруг вертикальной оси.
  static func flip3D(reduce: Bool) -> AnyTransition {
    reduce ? .opacity : .asymmetric(
      insertion: .modifier(active: Flip3D(angle: -90), identity: Flip3D(angle: 0)),
      removal: .modifier(active: Flip3D(angle: 90), identity: Flip3D(angle: 0)))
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
    .card(20)
    .accessibilityElement(children: .combine)
    .accessibilityIdentifier("home.spending")
  }
}
