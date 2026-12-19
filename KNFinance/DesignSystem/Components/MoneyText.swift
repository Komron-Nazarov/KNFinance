import Foundation
import SwiftUI
import UIKit

/// Сумма с учётом режима скрытого баланса и цвета зачислений.
struct MoneyText: View {
    @Environment(AppSettings.self) private var settings

    let money: Money
    var showSign = false
    var colorize = false
    var hideFraction = false
    var font: Font = .body

    var body: some View {
        Text(settings.hideBalances ? Money.hiddenPlaceholder : money.formatted(showSign: showSign, hideFraction: hideFraction))
            .font(font)
            .monospacedDigit()
            .foregroundStyle(colorize && money.isPositive ? Theme.income : Color.primary)
            .contentTransition(.numericText(value: money.doubleValue))
            .animation(.snappy, value: money)
            .accessibilityLabel(settings.hideBalances ? "Сумма скрыта" : money.formatted(showSign: showSign))
    }
}
