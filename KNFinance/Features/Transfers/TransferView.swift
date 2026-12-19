import Foundation
import SwiftUI
import UIKit

/// Переводы: по номеру телефона, на карту и между своими счетами.
struct TransferView: View {
    @Environment(BankStore.self) private var store
    @Environment(SessionManager.self) private var session
    @Environment(\.dismiss) private var dismiss

    @State private var mode: TransferPreset.Mode
    @State private var sourceAccountID: UUID?
    @State private var destinationAccountID: UUID?
    @State private var phone = ""
    @State private var recipientName: String?
    @State private var cardNumber = ""
    @State private var amountText = ""
    @State private var comment = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var receipt: Receipt?
    @State private var showConfirmation = false
    @State private var contactQuery = ""

    private let preset: TransferPreset

    init(preset: TransferPreset) {
        self.preset = preset
        _mode = State(initialValue: preset.mode)
    }

    private var amount: Decimal? { AmountParser.parse(amountText) }
    private var sourceAccount: Account? { sourceAccountID.flatMap { store.account(id: $0) } }

    private var destination: TransferDestination? {
        switch mode {
        case .phone:
            guard Validators.isValidPhone(phone) else { return nil }
            return .phone(PhoneFormatter.normalize(phone), name: recipientName)
        case .card:
            guard Validators.isValidCardNumber(cardNumber) else { return nil }
            return .card(number: CardNumberFormatter.digits(cardNumber))
        case .own:
            guard let destinationAccountID else { return nil }
            return .ownAccount(destinationAccountID)
        }
    }

    private var request: TransferRequest? {
        guard let sourceAccountID, let destination, let amount, amount > 0 else { return nil }
        return TransferRequest(sourceAccountID: sourceAccountID, destination: destination, amount: amount, comment: comment)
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
            .navigationTitle(receipt == nil ? "Перевод" : "")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if receipt == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Закрыть", systemImage: "xmark") { dismiss() }
                    }
                }
            }
        }
        .onAppear(perform: applyPreset)
        .interactiveDismissDisabled(isProcessing)
    }

    private var form: some View {
        Form {
            Section {
                Picker("Способ", selection: $mode.animation()) {
                    ForEach(TransferPreset.Mode.allCases) { mode in
                        Text(mode.title).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            Section {
                AccountPicker(title: "Откуда", accounts: store.debitableAccounts, selection: $sourceAccountID)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            switch mode {
            case .phone: phoneSection
            case .card: cardSection
            case .own: ownSection
            }

            Section {
                AmountField(text: $amountText, currency: sourceAccount?.currency ?? .tjs)
                if mode == .own, let request, let converted = convertedAmount(for: request) {
                    Label("Зачислим \(converted.formatted())", systemImage: "arrow.triangle.2.circlepath")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                TextField("Сообщение получателю", text: $comment, axis: .vertical)
                    .lineLimit(1...3)
            } header: {
                Text("Сумма")
            } footer: {
                Text(feeFooter)
            }

            if let errorMessage {
                Section {
                    Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                        .foregroundStyle(Theme.danger)
                }
            }

            Section {
                Button {
                    validateAndConfirm()
                } label: {
                    ZStack {
                        Text("Продолжить").opacity(isProcessing ? 0 : 1)
                        if isProcessing { ProgressView().tint(.white) }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .disabled(request == nil || isProcessing)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .accessibilityIdentifier("transfer.continue")
            }
        }
        .sheet(isPresented: $showConfirmation) {
            if let request {
                TransferConfirmationView(
                    request: request,
                    fee: store.fee(for: request),
                    source: sourceAccount,
                    recipient: recipientDescription,
                    onConfirm: {
                        showConfirmation = false
                        Task { await submit(request) }
                    }
                )
                .presentationDetents([.medium])
            }
        }
    }

    private var phoneSection: some View {
        Section("Получатель") {
            HStack {
                Text("+992").foregroundStyle(.secondary)
                TextField("93 123 45 67", text: $phone)
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .accessibilityIdentifier("transfer.phone")
                    .onChange(of: phone) { _, newValue in
                        let formatted = PhoneFormatter.formatLocalInput(newValue)
                        if formatted != newValue { phone = formatted }
                        let normalized = PhoneFormatter.normalize(formatted)
                        recipientName = store.contacts.first { $0.phone == normalized }?.name
                    }
            }
            if let recipientName {
                Label(recipientName, systemImage: "person.crop.circle.badge.checkmark")
                    .foregroundStyle(Theme.income)
            }
            ScrollView(.horizontal) {
                HStack(spacing: Theme.Spacing.m) {
                    ForEach(store.contacts) { contact in
                        Button {
                            phone = PhoneFormatter.formatLocalInput(contact.phone)
                            recipientName = contact.name
                        } label: {
                            VStack(spacing: 4) {
                                InitialsAvatar(initials: contact.initials, size: 44)
                                Text(contact.firstName).font(.caption2).foregroundStyle(.primary).lineLimit(1)
                                Text(contact.bankName).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                            }
                            .frame(width: 72)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
            .scrollIndicators(.hidden)
        }
    }

    private var cardSection: some View {
        Section {
            TextField("0000 0000 0000 0000", text: $cardNumber)
                .keyboardType(.numberPad)
                .textContentType(.creditCardNumber)
                .font(.body.monospaced())
                .onChange(of: cardNumber) { _, newValue in
                    let formatted = CardNumberFormatter.format(newValue)
                    if formatted != newValue { cardNumber = formatted }
                }
            if CardNumberFormatter.digits(cardNumber).count >= 16 && !Validators.isValidCardNumber(cardNumber) {
                Label("Номер карты указан с ошибкой", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(Theme.danger)
                    .font(.subheadline)
            }
        } header: {
            Text("Номер карты получателя")
        } footer: {
            Text("Переводы на карты VISA, Mastercard и Корти Милли любых банков.")
        }
    }

    private var ownSection: some View {
        Section {
            AccountPicker(
                title: "Куда",
                accounts: store.accounts.filter { $0.id != sourceAccountID },
                selection: $destinationAccountID
            )
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
        }
    }

    private var feeFooter: String {
        guard let request else { return "Внутри KN Finance — без комиссии." }
        let fee = store.fee(for: request)
        return fee.isZero ? "Без комиссии" : "Комиссия \(fee.formatted())"
    }

    private var recipientDescription: String {
        switch mode {
        case .phone: [recipientName, PhoneFormatter.format(phone)].compactMap { $0 }.joined(separator: "\n")
        case .card: CardNumberFormatter.masked(cardNumber)
        case .own: destinationAccountID.flatMap { store.account(id: $0)?.name } ?? ""
        }
    }

    private func convertedAmount(for request: TransferRequest) -> Money? {
        guard case .ownAccount(let id) = request.destination,
              let source = sourceAccount,
              let destination = store.account(id: id),
              source.currency != destination.currency
        else { return nil }
        return store.converter.convert(Money(request.amount, source.currency), to: destination.currency)
    }

    private func applyPreset() {
        guard sourceAccountID == nil else { return }
        sourceAccountID = preset.sourceAccountID ?? store.primaryAccount?.id
        destinationAccountID = preset.destinationAccountID
        if preset.mode == .own, destinationAccountID == sourceAccountID {
            sourceAccountID = store.debitableAccounts.first { $0.id != destinationAccountID }?.id
        }
        if let contactID = preset.contactID, let contact = store.contacts.first(where: { $0.id == contactID }) {
            phone = PhoneFormatter.formatLocalInput(contact.phone)
            recipientName = contact.name
        }
        if let number = preset.cardNumber { cardNumber = CardNumberFormatter.format(number) }
        if let amount = preset.amount { amountText = NSDecimalNumber(decimal: amount).stringValue }
    }

    private func validateAndConfirm() {
        guard let request else { return }
        do {
            try store.validate(request)
            errorMessage = nil
            showConfirmation = true
        } catch {
            withAnimation { errorMessage = error.localizedDescription }
        }
    }

    private func submit(_ request: TransferRequest) async {
        isProcessing = true
        defer { isProcessing = false }
        // Крупные переводы подтверждаем биометрией.
        if request.amount >= 5_000, session.canUseBiometrics {
            guard await session.biometrics.authenticate(reason: "Подтвердите перевод") else { return }
        }
        do {
            let result = try await store.transfer(request)
            withAnimation(.smooth) { receipt = result }
        } catch {
            withAnimation { errorMessage = error.localizedDescription }
        }
    }
}

/// Подтверждение перевода перед отправкой.
struct TransferConfirmationView: View {
    let request: TransferRequest
    let fee: Money
    let source: Account?
    let recipient: String
    let onConfirm: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let currency = source?.currency ?? .tjs
        let amount = Money(request.amount, currency)
        VStack(spacing: Theme.Spacing.l) {
            Text("Проверьте перевод")
                .font(.title2.weight(.bold))
            VStack(spacing: Theme.Spacing.s) {
                DetailRow(title: "Получатель", value: recipient)
                Divider()
                DetailRow(title: "Списать с", value: source?.name ?? "")
                Divider()
                DetailRow(title: "Сумма", value: amount.formatted())
                Divider()
                DetailRow(title: "Комиссия", value: fee.isZero ? "Без комиссии" : fee.formatted())
                Divider()
                DetailRow(title: "Итого", value: (amount + fee).formatted())
                    .font(.headline)
            }
            .glassCard()
            Button(action: onConfirm) {
                Text("Перевести \((amount + fee).formatted())")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .accessibilityIdentifier("transfer.confirm")
            Button("Изменить") { dismiss() }
        }
        .padding(Theme.Spacing.xl)
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return TransferView(preset: TransferPreset())
        .environment(dependencies.settings)
        .environment(dependencies.session)
        .environment(dependencies.store)
}
