import Foundation
import SwiftUI
import UIKit

/// Экран успешной операции с квитанцией.
struct ReceiptView: View {
    let receipt: Receipt
    let onDone: () -> Void

    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: Theme.Spacing.xl) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 88))
                    .foregroundStyle(.white, Theme.income)
                    .symbolEffect(.bounce, value: appeared)
                    .scaleEffect(appeared ? 1 : 0.5)
                    .opacity(appeared ? 1 : 0)
                    .padding(.top, Theme.Spacing.xl)

                VStack(spacing: Theme.Spacing.xs) {
                    Text(receipt.transaction.status == .pending ? "Операция в обработке" : "Готово!")
                        .font(.title.weight(.bold))
                    Text(receipt.transaction.amount.magnitude.formatted())
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    Text(receipt.recipient)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                }

                VStack(spacing: Theme.Spacing.s) {
                    DetailRow(title: "Операция", value: receipt.transaction.title)
                    Divider()
                    DetailRow(title: "Комиссия", value: receipt.fee.isZero ? "Без комиссии" : receipt.fee.formatted())
                    Divider()
                    DetailRow(title: "Дата", value: receipt.transaction.date.formatted(date: .abbreviated, time: .shortened))
                    Divider()
                    DetailRow(title: "Номер", value: receipt.transaction.reference, monospaced: true)
                    Divider()
                    DetailRow(title: "Статус", value: receipt.transaction.status.title)
                }
                .glassCard()

                ShareLink(item: receipt.shareText, subject: Text("Квитанция KN Finance")) {
                    Label("Поделиться квитанцией", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glass)
                .controlSize(.large)
            }
            .padding(Theme.Spacing.xl)
        }
        .safeAreaInset(edge: .bottom) {
            Button(action: onDone) {
                Text("Готово").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .padding(Theme.Spacing.xl)
            .accessibilityIdentifier("receipt.done")
        }
        .background(Theme.screenBackground)
        .sensoryFeedback(.success, trigger: appeared)
        .onAppear {
            withAnimation(.bouncy(duration: 0.6)) { appeared = true }
        }
    }
}
