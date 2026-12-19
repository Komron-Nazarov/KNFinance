import Foundation
import SwiftUI
import UIKit

/// Детали счёта: баланс, реквизиты, карты и операции.
struct AccountDetailView: View {
    let accountID: UUID

    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var copied = false

    var body: some View {
        if let account = store.account(id: accountID) {
            List {
                Section {
                    VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                        Label(account.kind.title, systemImage: account.kind.systemImage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        MoneyText(money: account.balance, font: .system(size: 36, weight: .bold, design: .rounded))
                        if let limit = account.creditLimit {
                            Text("Доступно \(account.available.formatted()) из лимита \(limit.formatted())")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        if let rate = account.interestRate {
                            Text(account.kind == .credit ? "Ставка \(rate.formatted())% годовых" : "Доходность \(rate.formatted())% годовых")
                                .font(.subheadline)
                                .foregroundStyle(account.kind == .credit ? Color.secondary : Theme.income)
                        }
                    }
                    .padding(.vertical, Theme.Spacing.xs)

                    if account.allowsDebit {
                        HStack(spacing: Theme.Spacing.s) {
                            Button("Перевести", systemImage: "arrow.up.right") {
                                router.present(.transfer(TransferPreset(mode: .phone, sourceAccountID: account.id)))
                            }
                            Button("Пополнить", systemImage: "plus") {
                                router.present(.transfer(TransferPreset(mode: .own, destinationAccountID: account.id)))
                            }
                        }
                        .buttonStyle(.glass)
                        .frame(maxWidth: .infinity)
                    }
                }

                Section("Реквизиты") {
                    DetailRow(title: "Номер счёта", value: account.number, monospaced: true)
                    DetailRow(title: "Валюта", value: "\(account.currency.flag) \(account.currency.localizedName)")
                    DetailRow(title: "Открыт", value: account.openedAt.formatted(date: .long, time: .omitted))
                    DetailRow(title: "Банк", value: "ОАО «KN Finance»")
                    DetailRow(title: "БИК", value: "350101626")
                    Button(copied ? "Скопировано" : "Скопировать реквизиты", systemImage: copied ? "checkmark" : "doc.on.doc") {
                        UIPasteboard.general.string = requisites(for: account)
                        copied = true
                    }
                    .sensoryFeedback(.success, trigger: copied)
                    ShareLink(item: requisites(for: account)) {
                        Label("Поделиться реквизитами", systemImage: "square.and.arrow.up")
                    }
                }

                let cards = store.cards(for: account.id)
                if !cards.isEmpty {
                    Section("Карты") {
                        ForEach(cards) { card in
                            NavigationLink(value: Route.card(card.id)) {
                                HStack {
                                    BankCardView(card: card, compact: true).frame(width: 72)
                                    VStack(alignment: .leading) {
                                        Text(card.title).font(.body.weight(.medium))
                                        Text(card.maskedNumber).font(.subheadline).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }

                Section("Операции") {
                    let transactions = store.transactions(forAccount: account.id)
                    if transactions.isEmpty {
                        Text("Операций пока нет").foregroundStyle(.secondary)
                    } else {
                        ForEach(transactions.prefix(30)) { transaction in
                            NavigationLink(value: Route.transaction(transaction.id)) {
                                TransactionRow(transaction: transaction)
                            }
                        }
                    }
                }
            }
            .navigationTitle(account.name)
            .navigationBarTitleDisplayMode(.inline)
        } else {
            ContentUnavailableView("Счёт не найден", systemImage: "questionmark.folder")
        }
    }

    private func requisites(for account: Account) -> String {
        """
        Получатель: \(store.profile?.fullName ?? "")
        Счёт: \(account.number)
        Валюта: \(account.currency.code)
        Банк: ОАО «KN Finance»
        БИК: 350101626
        """
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return NavigationStack { AccountDetailView(accountID: MockData.mainAccountID) }
        .environment(dependencies.settings)
        .environment(dependencies.store)
        .environment(dependencies.router)
}
