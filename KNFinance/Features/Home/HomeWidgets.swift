import Charts
import Foundation
import SwiftUI
import UIKit

/// Избранные контакты для быстрого перевода.
struct FavoriteContactsStrip: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        if !store.favoriteContacts.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                SectionHeader("Быстрый перевод")
                ScrollView(.horizontal) {
                    HStack(spacing: Theme.Spacing.m) {
                        ForEach(store.favoriteContacts) { contact in
                            Button {
                                router.present(.transfer(TransferPreset(mode: .phone, contactID: contact.id)))
                            } label: {
                                VStack(spacing: 6) {
                                    InitialsAvatar(initials: contact.initials, size: 56, color: color(for: contact))
                                    Text(contact.firstName)
                                        .font(.caption)
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)
                                }
                                .frame(width: 68)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .scrollIndicators(.hidden)
            }
        }
    }

    private func color(for contact: Contact) -> Color {
        let palette: [Color] = [.blue, .purple, .pink, .orange, .teal, .indigo]
        let index = abs(contact.name.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }) % palette.count
        return palette[index]
    }
}

/// Траты текущего месяца с мини-диаграммой.
struct SpendingSummaryCard: View {
    @Environment(BankStore.self) private var store

    private var monthInterval: DateInterval {
        Calendar.current.dateInterval(of: .month, for: .now) ?? DateInterval(start: .now, duration: 0)
    }

    var body: some View {
        let spending = store.spendingByCategory(in: monthInterval)
        let total = spending.reduce(Money.zero()) { $0 + $1.total }
        NavigationLink(value: Route.analytics) {
            HStack(spacing: Theme.Spacing.m) {
                VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                    Text("Траты в \(Date.now.formatted(.dateTime.month(.wide)))")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    MoneyText(money: total, hideFraction: true, font: .title2.weight(.bold))
                    HStack(spacing: 6) {
                        ForEach(spending.prefix(3)) { item in
                            Image(systemName: item.category.systemImage)
                                .font(.caption)
                                .foregroundStyle(item.category.color)
                        }
                        Text("Подробнее")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(Theme.brand)
                    }
                }
                Spacer()
                Chart(spending.prefix(6)) { item in
                    SectorMark(
                        angle: .value("Сумма", item.total.doubleValue),
                        innerRadius: .ratio(0.62),
                        angularInset: 1.5
                    )
                    .cornerRadius(3)
                    .foregroundStyle(item.category.color)
                }
                .frame(width: 84, height: 84)
                .accessibilityHidden(true)
            }
            .glassCard()
        }
        .buttonStyle(.plain)
    }
}

/// Плитка цели накопления.
struct GoalTile: View {
    let goal: SavingsGoal

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            HStack {
                Text(goal.emoji).font(.title)
                Spacer()
                if goal.isCompleted {
                    Image(systemName: "checkmark.seal.fill").foregroundStyle(Theme.income)
                }
            }
            Text(goal.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            MoneyText(money: goal.saved, hideFraction: true, font: .caption)
                .foregroundStyle(.secondary)
            ProgressView(value: goal.progress)
                .tint(goal.isCompleted ? Theme.income : Theme.brand)
        }
        .frame(height: 104)
        .glassCard(padding: Theme.Spacing.s)
    }
}

/// Курсы валют на главном экране.
struct RatesMiniCard: View {
    @Environment(BankStore.self) private var store

    var body: some View {
        NavigationLink(value: Route.rates) {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                HStack {
                    Text("Курсы валют")
                        .font(.headline)
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                HStack {
                    ForEach(store.rates) { rate in
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(rate.currency.flag) \(rate.currency.code)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(rate.sell.formatted(.number.precision(.fractionLength(rate.currency == .rub ? 3 : 2))))
                                .font(.body.weight(.semibold).monospacedDigit())
                            Text(String(format: "%+.2f%%", rate.change))
                                .font(.caption2)
                                .foregroundStyle(rate.change >= 0 ? Theme.income : Theme.danger)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .glassCard()
        }
        .buttonStyle(.plain)
    }
}
