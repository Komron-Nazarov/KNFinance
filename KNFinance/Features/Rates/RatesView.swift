import Charts
import Foundation
import SwiftUI
import UIKit

/// Курсы валют и конвертер.
struct RatesView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router

    @State private var amountText = "100"
    @State private var from: Currency = .usd
    @State private var to: Currency = .tjs

    var body: some View {
        List {
            Section {
                ForEach(store.rates) { rate in
                    HStack(spacing: Theme.Spacing.s) {
                        Text(rate.currency.flag).font(.largeTitle)
                        VStack(alignment: .leading) {
                            Text(rate.currency.code).font(.headline)
                            Text(rate.currency.localizedName).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Chart(Array(rate.history.enumerated()), id: \.offset) { point in
                            LineMark(x: .value("День", point.offset), y: .value("Курс", point.element))
                                .interpolationMethod(.catmullRom)
                                .foregroundStyle(rate.change >= 0 ? Theme.income : Theme.danger)
                        }
                        .chartXAxis(.hidden)
                        .chartYAxis(.hidden)
                        .chartYScale(domain: .automatic(includesZero: false))
                        .frame(width: 70, height: 32)
                        .accessibilityHidden(true)
                        VStack(alignment: .trailing) {
                            Text("\(format(rate.buy, rate.currency)) / \(format(rate.sell, rate.currency))")
                                .font(.subheadline.monospacedDigit())
                            Text(String(format: "%+.2f%%", rate.change))
                                .font(.caption)
                                .foregroundStyle(rate.change >= 0 ? Theme.income : Theme.danger)
                        }
                    }
                }
            } header: {
                Text("Покупка / продажа, смн")
            } footer: {
                Text("Курсы действуют для операций в приложении и обновляются в течение дня.")
            }

            Section("Конвертер") {
                HStack {
                    TextField("Сумма", text: $amountText)
                        .keyboardType(.decimalPad)
                        .font(.title3.monospacedDigit())
                        .onChange(of: amountText) { _, newValue in
                            let sanitized = AmountParser.sanitizeInput(newValue)
                            if sanitized != newValue { amountText = sanitized }
                        }
                    currencyPicker(selection: $from)
                }
                HStack {
                    Text(convertedText)
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .contentTransition(.numericText())
                    Spacer()
                    currencyPicker(selection: $to)
                }
                Button("Обменять между счетами", systemImage: "arrow.left.arrow.right") {
                    router.present(.exchange)
                }
            }
        }
        .navigationTitle("Курсы валют")
        .refreshable { await store.load() }
    }

    private var convertedText: String {
        guard let amount = AmountParser.parse(amountText),
              let result = store.converter.convert(Money(amount, from), to: to)
        else { return "—" }
        return result.formatted()
    }

    private func currencyPicker(selection: Binding<Currency>) -> some View {
        Picker("Валюта", selection: selection) {
            ForEach(Currency.allCases) { currency in
                Text("\(currency.flag) \(currency.code)").tag(currency)
            }
        }
        .labelsHidden()
        .fixedSize()
    }

    private func format(_ value: Decimal, _ currency: Currency) -> String {
        value.formatted(.number.precision(.fractionLength(currency == .rub ? 3 : 2)))
    }
}
