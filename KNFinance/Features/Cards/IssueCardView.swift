import Foundation
import SwiftUI
import UIKit

/// Выпуск виртуальной карты за несколько секунд.
struct IssueCardView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    @State private var accountID: UUID?
    @State private var isProcessing = false
    @State private var issued: Card?
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.xl) {
                if let issued {
                    BankCardView(card: issued, showsFullNumber: true)
                        .padding(.horizontal, Theme.Spacing.m)
                        .transition(.scale.combined(with: .opacity))
                    Text("Карта готова!")
                        .font(.title2.weight(.bold))
                    Text("Ей можно платить онлайн уже сейчас. Реквизиты доступны в разделе карты.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button {
                        dismiss()
                        router.homePath.append(.card(issued.id))
                    } label: {
                        Text("Открыть карту").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                } else {
                    Image(systemName: "creditcard.and.123")
                        .font(.system(size: 72))
                        .foregroundStyle(Theme.brandGradient)
                    Text("Виртуальная карта VISA")
                        .font(.title2.weight(.bold))
                    VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                        Label("Бесплатный выпуск и обслуживание", systemImage: "checkmark.circle.fill")
                        Label("Безопасные покупки в интернете", systemImage: "checkmark.circle.fill")
                        Label("Кешбэк 1% на все покупки", systemImage: "checkmark.circle.fill")
                    }
                    .foregroundStyle(.primary)
                    .symbolRenderingMode(.multicolor)
                    .glassCard()
                    AccountPicker(title: "Привязать к счёту", accounts: store.debitableAccounts, selection: $accountID)
                    if let errorMessage {
                        Text(errorMessage).foregroundStyle(Theme.danger).font(.footnote)
                    }
                    Spacer()
                    Button {
                        Task { await issue() }
                    } label: {
                        ZStack {
                            Text("Выпустить карту").opacity(isProcessing ? 0 : 1)
                            if isProcessing { ProgressView().tint(.white) }
                        }
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .buttonStyle(.glassProminent)
                    .controlSize(.large)
                    .disabled(accountID == nil || isProcessing)
                }
            }
            .padding(Theme.Spacing.xl)
            .background(Theme.screenBackground)
            .navigationTitle("Новая карта")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть", systemImage: "xmark") { dismiss() }
                }
            }
            .onAppear { if accountID == nil { accountID = store.primaryAccount?.id } }
        }
    }

    private func issue() async {
        guard let accountID else { return }
        isProcessing = true
        defer { isProcessing = false }
        do {
            let card = try await store.issueVirtualCard(for: accountID)
            withAnimation(.bouncy) { issued = card }
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
