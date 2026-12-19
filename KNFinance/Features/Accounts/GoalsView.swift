import Foundation
import SwiftUI
import UIKit

/// Цели накоплений.
struct GoalsView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            ForEach(store.goals) { goal in
                Button {
                    router.present(.topUpGoal(goal.id))
                } label: {
                    HStack(spacing: Theme.Spacing.m) {
                        Text(goal.emoji)
                            .font(.largeTitle)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(goal.title).font(.headline)
                                Spacer()
                                Text(goal.progress.formatted(.percent.precision(.fractionLength(0))))
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(goal.isCompleted ? Theme.income : Theme.brand)
                            }
                            ProgressView(value: goal.progress)
                                .tint(goal.isCompleted ? Theme.income : Theme.brand)
                            HStack {
                                MoneyText(money: goal.saved, hideFraction: true, font: .caption)
                                Text("из \(goal.target.formatted(hideFraction: true))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Spacer()
                                if let deadline = goal.deadline {
                                    Text("до \(deadline.formatted(.dateTime.day().month()))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
                .swipeActions {
                    Button("Удалить", systemImage: "trash", role: .destructive) {
                        store.deleteGoal(goal.id)
                    }
                }
            }
        }
        .overlay {
            if store.goals.isEmpty {
                ContentUnavailableView("Нет целей", systemImage: "target", description: Text("Создайте цель и копите на мечту."))
            }
        }
        .navigationTitle("Цели")
        .toolbar {
            Button("Новая цель", systemImage: "plus") { router.present(.newGoal) }
        }
    }
}

/// Пополнение цели.
struct GoalTopUpView: View {
    let goalID: UUID

    @Environment(BankStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var accountID: UUID?
    @State private var errorMessage: String?
    @State private var success = false

    var body: some View {
        NavigationStack {
            if let goal = store.goals.first(where: { $0.id == goalID }) {
                Form {
                    Section {
                        VStack(spacing: Theme.Spacing.s) {
                            Text(goal.emoji).font(.system(size: 56))
                            Text(goal.title).font(.title2.weight(.bold))
                            Gauge(value: goal.progress) {
                                EmptyView()
                            } currentValueLabel: {
                                Text(goal.progress.formatted(.percent.precision(.fractionLength(0))))
                            }
                            .gaugeStyle(.accessoryCircularCapacity)
                            .tint(Theme.brand)
                            .scaleEffect(1.4)
                            .padding(Theme.Spacing.s)
                            Text("Осталось \(goal.remaining.formatted(hideFraction: true))")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    Section("Сумма пополнения") {
                        AmountField(text: $amountText, currency: store.account(id: accountID ?? UUID())?.currency ?? .tjs)
                        AccountPicker(title: "Списать с", accounts: store.debitableAccounts, selection: $accountID)
                            .listRowInsets(EdgeInsets())
                            .listRowBackground(Color.clear)
                    }
                    if let errorMessage {
                        Section { Text(errorMessage).foregroundStyle(Theme.danger) }
                    }
                    Section {
                        Button {
                            topUp()
                        } label: {
                            Text("Пополнить").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(AmountParser.parse(amountText) == nil || accountID == nil)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    }
                }
                .navigationTitle("Пополнение цели")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Закрыть", systemImage: "xmark") { dismiss() }
                    }
                }
                .sensoryFeedback(.success, trigger: success)
            } else {
                ContentUnavailableView("Цель не найдена", systemImage: "target")
            }
        }
        .onAppear { if accountID == nil { accountID = store.primaryAccount?.id } }
    }

    private func topUp() {
        guard let amount = AmountParser.parse(amountText), let accountID else { return }
        do {
            try store.topUp(goalID: goalID, amount: amount, from: accountID)
            success.toggle()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Создание новой цели.
struct NewGoalView: View {
    @Environment(BankStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var emoji = "🎯"
    @State private var targetText = ""
    @State private var hasDeadline = false
    @State private var deadline = Calendar.current.date(byAdding: .month, value: 6, to: .now) ?? .now

    private let emojis = ["🎯", "🏖️", "🚗", "🏠", "💻", "📱", "🎓", "💍", "✈️", "🛡️"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Название") {
                    TextField("Например, отпуск", text: $title)
                }
                Section("Иконка") {
                    ScrollView(.horizontal) {
                        HStack {
                            ForEach(emojis, id: \.self) { item in
                                Button(item) { emoji = item }
                                    .font(.largeTitle)
                                    .padding(6)
                                    .background(emoji == item ? Theme.brand.opacity(0.2) : .clear, in: .circle)
                                    .buttonStyle(.plain)
                            }
                        }
                    }
                    .scrollIndicators(.hidden)
                }
                Section("Сколько нужно накопить") {
                    AmountField(text: $targetText, currency: .tjs)
                }
                Section {
                    Toggle("Срок", isOn: $hasDeadline.animation())
                    if hasDeadline {
                        DatePicker("Дата", selection: $deadline, in: Date.now..., displayedComponents: .date)
                    }
                }
            }
            .navigationTitle("Новая цель")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Создать") {
                        guard let target = AmountParser.parse(targetText) else { return }
                        store.addGoal(SavingsGoal(
                            title: title.trimmingCharacters(in: .whitespaces),
                            emoji: emoji,
                            target: Money(target, .tjs),
                            saved: .zero(.tjs),
                            deadline: hasDeadline ? deadline : nil
                        ))
                        dismiss()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || AmountParser.parse(targetText) == nil)
                }
            }
        }
    }
}
