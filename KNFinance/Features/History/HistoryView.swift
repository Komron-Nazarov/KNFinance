import Foundation
import SwiftUI
import UIKit

/// История операций с поиском, фильтрами и группировкой по дням.
struct HistoryView: View {
    @Environment(BankStore.self) private var store

    enum Filter: String, CaseIterable, Identifiable {
        case all
        case expenses
        case income
        case transfers

        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: "Все"
            case .expenses: "Расходы"
            case .income: "Поступления"
            case .transfers: "Переводы"
            }
        }
    }

    @State private var query = ""
    @State private var filter: Filter = .all
    @State private var category: TransactionCategory?
    @State private var accountID: UUID?

    private var filtered: [Transaction] {
        store.transactions.filter { transaction in
            switch filter {
            case .all: break
            case .expenses: if !transaction.amount.isNegative { return false }
            case .income: if !transaction.amount.isPositive { return false }
            case .transfers: if transaction.category != .transfers { return false }
            }
            if let category, transaction.category != category { return false }
            if let accountID, transaction.accountID != accountID { return false }
            let text = query.trimmingCharacters(in: .whitespaces)
            if !text.isEmpty {
                let haystack = [transaction.title, transaction.subtitle ?? "", transaction.category.title].joined(separator: " ")
                if !haystack.localizedCaseInsensitiveContains(text) { return false }
            }
            return true
        }
    }

    private var groups: [(day: Date, items: [Transaction])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filtered) { calendar.startOfDay(for: $0.date) }
        return grouped.keys.sorted(by: >).map { (day: $0, items: grouped[$0] ?? []) }
    }

    var body: some View {
        List {
            Section {
                Picker("Тип", selection: $filter) {
                    ForEach(Filter.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            ForEach(groups, id: \.day) { group in
                Section {
                    ForEach(group.items) { transaction in
                        NavigationLink(value: Route.transaction(transaction.id)) {
                            TransactionRow(transaction: transaction)
                        }
                    }
                } header: {
                    HStack {
                        Text(dayTitle(group.day))
                        Spacer()
                        let total = group.items
                            .filter { $0.amount.currency == .tjs }
                            .reduce(Money.zero()) { $0 + $1.amount }
                        Text(total.formatted(showSign: true))
                            .monospacedDigit()
                    }
                }
            }
        }
        .overlay {
            if filtered.isEmpty && store.loadState == .loaded {
                if query.isEmpty {
                    ContentUnavailableView("Нет операций", systemImage: "tray", description: Text("Измените фильтры, чтобы увидеть операции."))
                } else {
                    ContentUnavailableView.search(text: query)
                }
            }
        }
        .navigationTitle("История")
        .searchable(text: $query, prompt: "Магазин, получатель, категория")
        .refreshable { await store.load() }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Picker("Категория", selection: $category) {
                        Text("Все категории").tag(TransactionCategory?.none)
                        ForEach(TransactionCategory.allCases) { item in
                            Label(item.title, systemImage: item.systemImage).tag(Optional(item))
                        }
                    }
                    Picker("Счёт", selection: $accountID) {
                        Text("Все счета").tag(UUID?.none)
                        ForEach(store.accounts) { account in
                            Text(account.name).tag(Optional(account.id))
                        }
                    }
                    if category != nil || accountID != nil {
                        Button("Сбросить фильтры", systemImage: "xmark.circle", role: .destructive) {
                            category = nil
                            accountID = nil
                        }
                    }
                } label: {
                    Image(systemName: category == nil && accountID == nil
                          ? "line.3.horizontal.decrease.circle"
                          : "line.3.horizontal.decrease.circle.fill")
                }
                .accessibilityLabel("Фильтры")
            }
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink(value: Route.analytics) {
                    Image(systemName: "chart.pie")
                }
                .accessibilityLabel("Аналитика")
            }
        }
    }

    private func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Сегодня" }
        if calendar.isDateInYesterday(day) { return "Вчера" }
        return day.formatted(.dateTime.day().month(.wide).weekday(.wide))
    }
}

/// Подробности операции.
struct TransactionDetailView: View {
    let transactionID: UUID

    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var showDispute = false

    var body: some View {
        if let transaction = store.transactions.first(where: { $0.id == transactionID }) {
            List {
                Section {
                    VStack(spacing: Theme.Spacing.s) {
                        CategoryIcon(category: transaction.category, size: 64)
                        Text(transaction.title)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                        MoneyText(money: transaction.amount, showSign: true, colorize: true, font: .system(size: 36, weight: .bold, design: .rounded))
                        Label(transaction.status.title, systemImage: statusImage(transaction.status))
                            .font(.subheadline)
                            .foregroundStyle(statusColor(transaction.status))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.Spacing.s)
                }

                Section("Детали") {
                    DetailRow(title: "Дата и время", value: transaction.date.formatted(date: .long, time: .shortened))
                    DetailRow(title: "Категория", value: transaction.category.title)
                    if let subtitle = transaction.subtitle {
                        DetailRow(title: "Описание", value: subtitle)
                    }
                    if let account = store.account(id: transaction.accountID) {
                        DetailRow(title: "Счёт", value: account.name)
                    }
                    if let cardID = transaction.cardID, let card = store.card(id: cardID) {
                        DetailRow(title: "Карта", value: "\(card.title) \(card.maskedNumber)")
                    }
                    if let cashback = transaction.cashback, cashback.isPositive {
                        DetailRow(title: "Кешбэк", value: cashback.formatted(showSign: true))
                    }
                    DetailRow(title: "Номер операции", value: transaction.reference, monospaced: true)
                }

                Section {
                    ShareLink(
                        item: Receipt(transaction: transaction, fee: .zero(transaction.amount.currency), recipient: transaction.subtitle ?? transaction.title).shareText
                    ) {
                        Label("Квитанция", systemImage: "doc.text")
                    }
                    if transaction.amount.isNegative && transaction.kind == .transfer {
                        Button("Повторить перевод", systemImage: "arrow.clockwise") {
                            router.present(.transfer(TransferPreset(
                                mode: .phone,
                                sourceAccountID: transaction.accountID,
                                amount: transaction.amount.magnitude.amount
                            )))
                        }
                    }
                    if transaction.kind == .purchase {
                        Button("Оспорить операцию", systemImage: "exclamationmark.bubble") { showDispute = true }
                    }
                }
            }
            .navigationTitle("Операция")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Заявка создана", isPresented: $showDispute) {
                Button("OK") {}
            } message: {
                Text("Мы рассмотрим обращение в течение 10 рабочих дней и сообщим результат в чате.")
            }
        } else {
            ContentUnavailableView("Операция не найдена", systemImage: "doc.questionmark")
        }
    }

    private func statusImage(_ status: Transaction.Status) -> String {
        switch status {
        case .completed: "checkmark.circle.fill"
        case .pending: "clock.fill"
        case .declined: "xmark.octagon.fill"
        }
    }

    private func statusColor(_ status: Transaction.Status) -> Color {
        switch status {
        case .completed: Theme.income
        case .pending: .orange
        case .declined: Theme.danger
        }
    }
}
