import Foundation
import SwiftUI
import UIKit

/// Форма оплаты услуги с подтверждением и квитанцией.
struct PaymentFormView: View {
    @Environment(BankStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    @State private var providerID: String?
    @State private var accountField = ""
    @State private var amountText = ""
    @State private var sourceAccountID: UUID?
    @State private var saveAsTemplate = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var receipt: Receipt?

    private let templateID: UUID?

    init(providerID: String?, templateID: UUID?) {
        _providerID = State(initialValue: providerID)
        self.templateID = templateID
    }

    private var provider: PaymentProvider? { providerID.flatMap { store.provider(id: $0) } }
    private var amount: Decimal? { AmountParser.parse(amountText) }
    private var sourceAccount: Account? { sourceAccountID.flatMap { store.account(id: $0) } }

    private var request: PaymentRequest? {
        guard let provider, let amount, let sourceAccountID else { return nil }
        let field = provider.isPhoneNumber ? PhoneFormatter.normalize(accountField) : accountField
        return PaymentRequest(sourceAccountID: sourceAccountID, provider: provider, accountField: field, amount: amount)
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
            .navigationTitle(provider?.name ?? "Оплата услуг")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if receipt == nil {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Закрыть", systemImage: "xmark") { dismiss() }
                    }
                }
            }
        }
        .onAppear(perform: prefill)
        .interactiveDismissDisabled(isProcessing)
    }

    private var form: some View {
        Form {
            Section("Поставщик") {
                Picker("Услуга", selection: $providerID) {
                    Text("Выберите").tag(String?.none)
                    ForEach(PaymentCategory.allCases) { category in
                        Section(category.title) {
                            ForEach(store.providers.filter { $0.category == category }) { item in
                                Text(item.name).tag(Optional(item.id))
                            }
                        }
                    }
                }
            }

            if let provider {
                Section(provider.accountFieldTitle) {
                    HStack {
                        if provider.isPhoneNumber {
                            Text("+992").foregroundStyle(.secondary)
                        }
                        TextField(provider.accountFieldPlaceholder, text: $accountField)
                            .keyboardType(provider.isPhoneNumber ? .phonePad : .asciiCapable)
                            .textContentType(provider.isPhoneNumber ? .telephoneNumber : nil)
                            .autocorrectionDisabled()
                            .onChange(of: accountField) { _, newValue in
                                guard provider.isPhoneNumber else { return }
                                let formatted = PhoneFormatter.formatLocalInput(newValue)
                                if formatted != newValue { accountField = formatted }
                            }
                    }
                }

                Section {
                    AmountField(text: $amountText, currency: sourceAccount?.currency ?? .tjs)
                    if provider.isPhoneNumber {
                        HStack {
                            ForEach([20, 50, 100, 200], id: \.self) { value in
                                Button("\(value)") { amountText = "\(value)" }
                                    .buttonStyle(.glass)
                            }
                        }
                    }
                } header: {
                    Text("Сумма")
                } footer: {
                    Text("От \(Money(provider.minAmount).formatted(hideFraction: true)) до \(Money(provider.maxAmount).formatted(hideFraction: true)). \(feeDescription)")
                }

                Section {
                    AccountPicker(title: "Списать с", accounts: store.debitableAccounts, selection: $sourceAccountID)
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    if templateID == nil {
                        Toggle("Сохранить как шаблон", isOn: $saveAsTemplate)
                    }
                }

                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.circle.fill")
                            .foregroundStyle(Theme.danger)
                    }
                }

                Section {
                    Button {
                        Task { await submit() }
                    } label: {
                        ZStack {
                            Text(payTitle).opacity(isProcessing ? 0 : 1)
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
                }
            }
        }
    }

    private var feeDescription: String {
        guard let request else { return "" }
        let fee = store.fee(for: request)
        return fee.isZero ? "Без комиссии." : "Комиссия \(fee.formatted())."
    }

    private var payTitle: String {
        guard let request else { return "Оплатить" }
        let total = Money(request.amount, sourceAccount?.currency ?? .tjs) + store.fee(for: request)
        return "Оплатить \(total.formatted())"
    }

    private func prefill() {
        if sourceAccountID == nil { sourceAccountID = store.primaryAccount?.id }
        guard let templateID, let template = store.templates.first(where: { $0.id == templateID }) else { return }
        providerID = template.providerID
        let isPhone = store.provider(id: template.providerID)?.isPhoneNumber ?? false
        accountField = isPhone ? PhoneFormatter.formatLocalInput(template.accountField) : template.accountField
        amountText = NSDecimalNumber(decimal: template.amount).stringValue
    }

    private func submit() async {
        guard let request else { return }
        errorMessage = nil
        isProcessing = true
        defer { isProcessing = false }
        do {
            let result = try await store.pay(request)
            if saveAsTemplate {
                store.addTemplate(PaymentTemplate(
                    name: request.provider.name,
                    providerID: request.provider.id,
                    accountField: request.accountField,
                    amount: request.amount
                ))
            }
            withAnimation(.smooth) { receipt = result }
        } catch {
            withAnimation { errorMessage = error.localizedDescription }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return PaymentFormView(providerID: "tcell", templateID: nil)
        .environment(dependencies.settings)
        .environment(dependencies.store)
}
