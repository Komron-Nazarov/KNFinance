import Foundation
import SwiftUI
import UIKit

/// Обмен валюты между своими счетами по курсу банка.
struct ExchangeView: View {
    @Environment(BankStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var fromID: UUID?
    @State private var toID: UUID?
    @State private var amountText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var receipt: Receipt?

    private var from: Account? { fromID.flatMap { store.account(id: $0) } }
    private var to: Account? { toID.flatMap { store.account(id: $0) } }

    private var converted: Money? {
        guard let from, let to, let amount = AmountParser.parse(amountText) else { return nil }
        return store.converter.convert(Money(amount, from.currency), to: to.currency)
    }

    var body: some View {
        NavigationStack {
            Group {
                if let receipt {
                    ReceiptView(receipt: receipt) { dismiss() }
                } else {
                    form
                }
            }
            .navigationTitle("Обмен валюты")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if receipt == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Закрыть", systemImage: "xmark") { dismiss() }
                    }
                }
            }
        }
        .onAppear {
            guard fromID == nil else { return }
            fromID = store.debitableAccounts.first { $0.currency == .tjs }?.id
            toID = store.debitableAccounts.first { $0.currency != .tjs }?.id
        }
    }

    private var form: some View {
        Form {
            Section {
                AccountPicker(title: "Продаю", accounts: store.debitableAccounts, selection: $fromID)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                AmountField(text: $amountText, currency: from?.currency ?? .tjs)
            }

            Section {
                HStack {
                    Spacer()
                    Button {
                        withAnimation(.snappy) {
                            let previous = fromID
                            fromID = toID
                            toID = previous
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                            .font(.title3.weight(.semibold))
                            .frame(width: 44, height: 44)
                            .glassEffect(.regular.interactive(), in: .circle)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Поменять местами")
                    Spacer()
                }
                .listRowBackground(Color.clear)
            }

            Section {
                AccountPicker(title: "Покупаю", accounts: store.debitableAccounts.filter { $0.id != fromID }, selection: $toID)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                HStack {
                    Text("Получу")
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(converted?.formatted() ?? "—")
                        .font(.title2.weight(.bold).monospacedDigit())
                        .contentTransition(.numericText())
                }
            } footer: {
                Text(rateDescription)
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.circle.fill").foregroundStyle(Theme.danger)
                }
            }

            Section {
                Button {
                    Task { await submit() }
                } label: {
                    Text("Обменять").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .disabled(converted == nil || isProcessing)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }
        }
    }

    private var rateDescription: String {
        guard let from, let to, from.currency != to.currency else { return "Выберите счета в разных валютах" }
        let unit = Money(1, from.currency)
        guard let value = store.converter.convert(unit, to: to.currency) else { return "" }
        if value.amount < 1, let inverse = store.converter.convert(Money(1, to.currency), to: from.currency) {
            return "Курс: 1 \(to.currency.code) = \(inverse.formatted()) · без комиссии"
        }
        return "Курс: 1 \(from.currency.code) = \(value.formatted()) · без комиссии"
    }

    private func submit() async {
        guard let fromID, let toID, let amount = AmountParser.parse(amountText) else { return }
        isProcessing = true
        defer { isProcessing = false }
        do {
            let result = try await store.transfer(TransferRequest(sourceAccountID: fromID, destination: .ownAccount(toID), amount: amount, comment: ""))
            withAnimation { receipt = result }
        } catch {
            withAnimation { errorMessage = error.localizedDescription }
        }
    }
}
