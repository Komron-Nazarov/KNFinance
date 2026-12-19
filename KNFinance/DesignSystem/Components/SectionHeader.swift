import Foundation
import SwiftUI
import UIKit

/// Заголовок секции с необязательной кнопкой «Все».
struct SectionHeader<Trailing: View>: View {
    let title: String
    @ViewBuilder var trailing: Trailing

    init(_ title: String, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title3.weight(.bold))
            Spacer()
            trailing
                .font(.subheadline.weight(.medium))
        }
        .accessibilityAddTraits(.isHeader)
    }
}

extension SectionHeader where Trailing == EmptyView {
    init(_ title: String) {
        self.init(title) { EmptyView() }
    }
}

/// Кнопка быстрого действия на главном экране.
struct QuickActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: Theme.Spacing.xs) {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .frame(width: 56, height: 56)
                    .glassEffect(.regular.tint(Theme.brand.opacity(0.25)).interactive(), in: .circle)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}

/// Поле ввода суммы с выбором валюты.
struct AmountField: View {
    @Binding var text: String
    let currency: Currency
    var prompt = "0"

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: Theme.Spacing.xs) {
            TextField(prompt, text: $text)
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .keyboardType(.decimalPad)
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .accessibilityIdentifier("amount.field")
                .onChange(of: text) { _, newValue in
                    let sanitized = AmountParser.sanitizeInput(newValue)
                    if sanitized != newValue { text = sanitized }
                }
            Text(currency.symbol)
                .font(.title.weight(.semibold))
                .foregroundStyle(.secondary)
        }
    }
}

/// Выбор счёта списания.
struct AccountPicker: View {
    let title: String
    let accounts: [Account]
    @Binding var selection: UUID?

    @Environment(AppSettings.self) private var settings

    var body: some View {
        Menu {
            Picker(title, selection: $selection) {
                ForEach(accounts) { account in
                    Text("\(account.name) · \(settings.hideBalances ? Money.hiddenPlaceholder : account.available.formatted())")
                        .tag(Optional(account.id))
                }
            }
        } label: {
            HStack(spacing: Theme.Spacing.s) {
                let account = accounts.first { $0.id == selection }
                CategoryIcon(systemImage: account?.kind.systemImage ?? "creditcard", color: Theme.brand, size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(account?.name ?? "Выберите счёт")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
                Spacer()
                if let account {
                    MoneyText(money: account.available, font: .subheadline)
                        .foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .glassCard(padding: Theme.Spacing.s)
        }
        .buttonStyle(.plain)
    }
}

/// Строка «название — значение» для квитанций и деталей.
struct DetailRow: View {
    let title: String
    let value: String
    var monospaced = false

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: Theme.Spacing.m)
            Text(value)
                .multilineTextAlignment(.trailing)
                .font(monospaced ? .body.monospaced() : .body)
                .textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
    }
}
