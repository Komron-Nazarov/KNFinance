import Foundation
import SwiftUI
import UIKit

/// Строка операции в списках.
struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: Theme.Spacing.s) {
            CategoryIcon(category: transaction.category)
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(.body.weight(.medium))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    if transaction.status != .completed {
                        Image(systemName: transaction.status == .pending ? "clock" : "xmark.octagon")
                            .foregroundStyle(transaction.status == .pending ? Color.orange : Theme.danger)
                    }
                    Text(transaction.subtitle ?? transaction.category.title)
                        .lineLimit(1)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: Theme.Spacing.xs)
            VStack(alignment: .trailing, spacing: 2) {
                MoneyText(money: transaction.amount, showSign: true, colorize: true, font: .body.weight(.semibold))
                if let cashback = transaction.cashback, cashback.isPositive {
                    Text("+\(cashback.formatted()) кешбэк")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
