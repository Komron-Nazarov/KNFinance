import Charts
import Foundation
import SwiftUI
import UIKit

/// Аналитика расходов и доходов на Swift Charts.
struct AnalyticsView: View {
    @Environment(BankStore.self) private var store

    enum Period: String, CaseIterable, Identifiable {
        case week
        case month
        case quarter

        var id: String { rawValue }

        var title: String {
            switch self {
            case .week: "Неделя"
            case .month: "Месяц"
            case .quarter: "3 месяца"
            }
        }

        func interval(now: Date = .now) -> DateInterval {
            let calendar = Calendar.current
            switch self {
            case .week:
                let start = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)) ?? now
                return DateInterval(start: start, end: now)
            case .month:
                return calendar.dateInterval(of: .month, for: now) ?? DateInterval(start: now, duration: 0)
            case .quarter:
                let start = calendar.date(byAdding: .month, value: -3, to: now) ?? now
                return DateInterval(start: start, end: now)
            }
        }
    }

    @State private var period: Period = .month
    @State private var selectedAngle: Double?

    var body: some View {
        let spending = store.spendingByCategory(in: period.interval())
        let total = spending.reduce(Money.zero()) { $0 + $1.total }
        let summaries = store.monthlySummaries(months: 6)

        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                Picker("Период", selection: $period.animation()) {
                    ForEach(Period.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)

                VStack(spacing: Theme.Spacing.m) {
                    Chart(spending) { item in
                        SectorMark(
                            angle: .value("Сумма", item.total.doubleValue),
                            innerRadius: .ratio(0.65),
                            angularInset: 2
                        )
                        .cornerRadius(4)
                        .foregroundStyle(item.category.color)
                        .opacity(selected(in: spending) == nil || selected(in: spending)?.category == item.category ? 1 : 0.35)
                    }
                    .chartAngleSelection(value: $selectedAngle)
                    .chartBackground { _ in
                        VStack(spacing: 2) {
                            if let item = selected(in: spending) {
                                Text(item.category.title).font(.caption).foregroundStyle(.secondary)
                                MoneyText(money: item.total, hideFraction: true, font: .title3.weight(.bold))
                            } else {
                                Text("Всего").font(.caption).foregroundStyle(.secondary)
                                MoneyText(money: total, hideFraction: true, font: .title3.weight(.bold))
                            }
                        }
                    }
                    .frame(height: 240)
                    .animation(.smooth, value: period)
                }
                .glassCard()

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    SectionHeader("По категориям")
                    VStack(spacing: Theme.Spacing.s) {
                        ForEach(spending) { item in
                            HStack(spacing: Theme.Spacing.s) {
                                CategoryIcon(category: item.category, size: 36)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(item.category.title).font(.subheadline.weight(.medium))
                                        Spacer()
                                        MoneyText(money: item.total, font: .subheadline.weight(.semibold))
                                    }
                                    ProgressView(value: total.amount > 0 ? item.total.doubleValue / total.doubleValue : 0)
                                        .tint(item.category.color)
                                    Text("\(item.count) операций")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        if spending.isEmpty {
                            Text("За выбранный период трат нет").foregroundStyle(.secondary)
                        }
                    }
                    .glassCard()
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    SectionHeader("Доходы и расходы")
                    Chart {
                        ForEach(summaries) { summary in
                            BarMark(
                                x: .value("Месяц", summary.month, unit: .month),
                                y: .value("Сумма", summary.income.doubleValue)
                            )
                            .foregroundStyle(by: .value("Тип", "Доходы"))
                            .position(by: .value("Тип", "Доходы"))
                            .cornerRadius(4)
                            BarMark(
                                x: .value("Месяц", summary.month, unit: .month),
                                y: .value("Сумма", summary.expenses.doubleValue)
                            )
                            .foregroundStyle(by: .value("Тип", "Расходы"))
                            .position(by: .value("Тип", "Расходы"))
                            .cornerRadius(4)
                        }
                    }
                    .chartForegroundStyleScale(["Доходы": Theme.income, "Расходы": Theme.brand])
                    .chartXAxis {
                        AxisMarks(values: .stride(by: .month)) { _ in
                            AxisValueLabel(format: .dateTime.month(.abbreviated), centered: true)
                        }
                    }
                    .frame(height: 220)
                    .glassCard()
                }

                InsightsCard(spending: spending, total: total)
            }
            .padding(Theme.Spacing.m)
        }
        .background(Theme.screenBackground)
        .navigationTitle("Аналитика")
    }

    private func selected(in spending: [CategorySpending]) -> CategorySpending? {
        guard let selectedAngle else { return nil }
        var cumulative = 0.0
        for item in spending {
            cumulative += item.total.doubleValue
            if selectedAngle <= cumulative { return item }
        }
        return nil
    }
}

/// Персональные советы на основе трат.
struct InsightsCard: View {
    let spending: [CategorySpending]
    let total: Money

    var body: some View {
        if let top = spending.first, total.amount > 0 {
            let share = top.total.doubleValue / total.doubleValue
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                Label("Совет", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.brand)
                Text("Больше всего вы тратите на «\(top.category.title)» — \(share.formatted(.percent.precision(.fractionLength(0)))) всех расходов. Установите лимит или создайте цель, чтобы откладывать разницу.")
                    .font(.subheadline)
            }
            .glassCard()
        }
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return NavigationStack { AnalyticsView() }
        .environment(dependencies.settings)
        .environment(dependencies.store)
}
