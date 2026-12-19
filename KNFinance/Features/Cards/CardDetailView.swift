import Foundation
import SwiftUI
import UIKit

/// Управление картой: реквизиты, блокировка, лимиты, настройки безопасности.
struct CardDetailView: View {
    let cardID: UUID

    @Environment(BankStore.self) private var store
    @Environment(SessionManager.self) private var session
    @Environment(AppRouter.self) private var router

    @State private var showsDetails = false
    @State private var isFlipped = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showFreezeConfirmation = false
    @State private var showLimits = false
    @State private var showPINChanged = false
    @State private var feedback = false

    var body: some View {
        if let card = store.card(id: cardID) {
            List {
                Section {
                    cardHeader(card)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                }

                Section {
                    GlassEffectContainer {
                        HStack(spacing: Theme.Spacing.s) {
                            actionButton(
                                title: showsDetails ? "Скрыть" : "Реквизиты",
                                systemImage: showsDetails ? "eye.slash" : "eye"
                            ) { Task { await toggleDetails() } }
                            actionButton(
                                title: card.isFrozen ? "Разблокировать" : "Заблокировать",
                                systemImage: card.isFrozen ? "lock.open" : "snowflake"
                            ) {
                                if card.isFrozen {
                                    Task { await setFrozen(false) }
                                } else {
                                    showFreezeConfirmation = true
                                }
                            }
                            actionButton(title: "Лимиты", systemImage: "slider.horizontal.3") { showLimits = true }
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }

                if let account = store.account(id: card.accountID) {
                    Section("Счёт карты") {
                        NavigationLink(value: Route.account(account.id)) {
                            AccountRow(account: account)
                        }
                    }
                }

                Section {
                    toggle("Бесконтактная оплата", systemImage: "wave.3.right", isOn: card.isContactlessEnabled) { $0.isContactlessEnabled = $1 }
                    toggle("Оплата в интернете", systemImage: "globe", isOn: card.isOnlinePaymentsEnabled) { $0.isOnlinePaymentsEnabled = $1 }
                    toggle("Оплата за границей", systemImage: "airplane", isOn: card.isAbroadPaymentsEnabled) { $0.isAbroadPaymentsEnabled = $1 }
                } header: {
                    Text("Безопасность")
                } footer: {
                    Text("Отключите ненужные способы оплаты, чтобы снизить риск мошенничества.")
                }

                Section("Оформление") {
                    ScrollView(.horizontal) {
                        HStack(spacing: Theme.Spacing.s) {
                            ForEach(Card.Design.allCases, id: \.self) { design in
                                Button {
                                    Task { await update { $0.design = design } }
                                } label: {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(design.gradient)
                                        .frame(width: 56, height: 36)
                                        .overlay {
                                            if card.design == design {
                                                Image(systemName: "checkmark").foregroundStyle(.white).bold()
                                            }
                                        }
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel(design.title)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                }

                Section("Ещё") {
                    Button("Сменить PIN-код карты", systemImage: "key") {
                        showPINChanged = true
                    }
                    Button("Добавить в Apple Wallet", systemImage: "wallet.pass") {}
                        .disabled(true)
                    LabeledContent("Кешбэк", value: "\(card.cashbackPercent.formatted())%")
                    LabeledContent("Тип", value: "\(card.kind.title) · \(card.network.title)")
                }

                Section("Операции по карте") {
                    let transactions = store.transactions(forCard: card.id)
                    if transactions.isEmpty {
                        Text("Операций по карте пока нет").foregroundStyle(.secondary)
                    }
                    ForEach(transactions.prefix(20)) { transaction in
                        NavigationLink(value: Route.transaction(transaction.id)) {
                            TransactionRow(transaction: transaction)
                        }
                    }
                }
            }
            .navigationTitle(card.title)
            .navigationBarTitleDisplayMode(.inline)
            .disabled(isSaving)
            .sensoryFeedback(.impact, trigger: feedback)
            .confirmationDialog("Заблокировать карту?", isPresented: $showFreezeConfirmation, titleVisibility: .visible) {
                Button("Заблокировать", role: .destructive) { Task { await setFrozen(true) } }
            } message: {
                Text("Все операции по карте будут отклоняться, пока вы её не разблокируете.")
            }
            .alert("Ошибка", isPresented: .constant(errorMessage != nil)) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("PIN-код отправлен", isPresented: $showPINChanged) {
                Button("OK") {}
            } message: {
                Text("Новый PIN-код карты придёт в SMS на привязанный номер.")
            }
            .sheet(isPresented: $showLimits) {
                CardLimitsView(card: card)
            }
            .onDisappear { showsDetails = false }
        } else {
            ContentUnavailableView("Карта не найдена", systemImage: "creditcard.trianglebadge.exclamationmark")
        }
    }

    private func cardHeader(_ card: Card) -> some View {
        ZStack {
            if isFlipped {
                CardBackView(card: card, revealed: showsDetails)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else {
                BankCardView(card: card, balance: store.account(id: card.accountID)?.balance, showsFullNumber: showsDetails)
            }
        }
        .rotation3DEffect(.degrees(isFlipped ? 180 : 0), axis: (x: 0, y: 1, z: 0))
        .onTapGesture {
            withAnimation(.spring(duration: 0.6)) { isFlipped.toggle() }
        }
        .padding(.horizontal, Theme.Spacing.m)
        .padding(.vertical, Theme.Spacing.s)
        .accessibilityHint("Коснитесь, чтобы перевернуть карту")
    }

    private func actionButton(title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: systemImage).font(.title3)
                Text(title).font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Theme.Spacing.s)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: Theme.Radius.m))
        }
        .buttonStyle(.plain)
    }

    private func toggle(_ title: String, systemImage: String, isOn: Bool, apply: @escaping (inout Card, Bool) -> Void) -> some View {
        Toggle(isOn: Binding(
            get: { isOn },
            set: { newValue in Task { await update { apply(&$0, newValue) } } }
        )) {
            Label(title, systemImage: systemImage)
        }
    }

    private func toggleDetails() async {
        if showsDetails {
            withAnimation { showsDetails = false }
            return
        }
        // Реквизиты показываем только после повторной аутентификации.
        let authorized = session.biometrics.isAvailable
            ? await session.biometrics.authenticate(reason: "Показать реквизиты карты")
            : true
        if authorized {
            withAnimation { showsDetails = true }
        }
    }

    private func update(_ change: (inout Card) -> Void) async {
        guard var card = store.card(id: cardID) else { return }
        change(&card)
        isSaving = true
        defer { isSaving = false }
        do {
            try await store.updateCard(card)
            feedback.toggle()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func setFrozen(_ frozen: Bool) async {
        isSaving = true
        defer { isSaving = false }
        do {
            try await store.setCardFrozen(cardID, frozen: frozen)
            feedback.toggle()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

/// Оборотная сторона карты с CVV.
struct CardBackView: View {
    let card: Card
    let revealed: Bool

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(card.design.gradient)
            VStack(alignment: .leading, spacing: Theme.Spacing.m) {
                Rectangle()
                    .fill(.black.opacity(0.75))
                    .frame(height: 44)
                    .padding(.top, Theme.Spacing.l)
                HStack {
                    Text(revealed ? card.formattedNumber : card.maskedNumber)
                        .font(.callout.monospaced())
                    Spacer()
                    Text("CVV \(revealed ? cvv : "•••")")
                        .font(.callout.monospaced().weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.9), in: .rect(cornerRadius: 6))
                        .foregroundStyle(.black)
                }
                .padding(.horizontal, Theme.Spacing.l)
                Spacer()
                Text("Никому не сообщайте CVV и коды из SMS")
                    .font(.caption2)
                    .padding([.horizontal, .bottom], Theme.Spacing.l)
            }
            .foregroundStyle(.white)
        }
        .aspectRatio(1.586, contentMode: .fit)
    }

    /// Демо-CVV, детерминированно вычисленный из номера.
    private var cvv: String {
        let sum = card.number.compactMap(\.wholeNumberValue).enumerated().reduce(0) { $0 + $1.element * ($1.offset + 7) }
        return String(format: "%03d", sum % 1000)
    }
}

/// Настройка лимитов карты.
struct CardLimitsView: View {
    let card: Card

    @Environment(BankStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var limits: Card.Limits
    @State private var isSaving = false

    init(card: Card) {
        self.card = card
        _limits = State(initialValue: card.limits)
    }

    var body: some View {
        NavigationStack {
            Form {
                limitSection("Покупки в день", value: $limits.dailyPurchase, range: 1_000...100_000)
                limitSection("Снятие наличных в день", value: $limits.dailyWithdrawal, range: 500...50_000)
                limitSection("Онлайн-покупки в месяц", value: $limits.monthlyOnline, range: 1_000...200_000)
            }
            .navigationTitle("Лимиты")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        Task {
                            isSaving = true
                            var updated = card
                            updated.limits = limits
                            try? await store.updateCard(updated)
                            isSaving = false
                            dismiss()
                        }
                    }
                    .disabled(isSaving || limits == card.limits)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func limitSection(_ title: String, value: Binding<Decimal>, range: ClosedRange<Double>) -> some View {
        Section(title) {
            VStack(alignment: .leading) {
                Text(Money(value.wrappedValue, .tjs).formatted(hideFraction: true))
                    .font(.title3.weight(.semibold).monospacedDigit())
                Slider(
                    value: Binding(
                        get: { NSDecimalNumber(decimal: value.wrappedValue).doubleValue },
                        set: { value.wrappedValue = Decimal((($0 / 500).rounded() * 500)) }
                    ),
                    in: range
                )
            }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return NavigationStack { CardDetailView(cardID: MockData.mainCardID) }
        .environment(dependencies.settings)
        .environment(dependencies.session)
        .environment(dependencies.store)
        .environment(dependencies.router)
}
