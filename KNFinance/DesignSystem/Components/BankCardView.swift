import Foundation
import SwiftUI
import UIKit

/// Визуализация банковской карты.
struct BankCardView: View {
    let card: Card
    var balance: Money?
    var showsFullNumber = false
    var compact = false

    @Environment(AppSettings.self) private var settings

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                .fill(card.design.gradient)
            decoration
            content
                .padding(compact ? Theme.Spacing.s : Theme.Spacing.l)
                .foregroundStyle(.white)
        }
        .aspectRatio(1.586, contentMode: .fit)
        .saturation(card.isFrozen ? 0.2 : 1)
        .shadow(color: .black.opacity(0.18), radius: 16, y: 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(card.title), \(card.network.title), карта \(card.last4)\(card.isFrozen ? ", заблокирована" : "")")
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 10) {
            HStack {
                Text(card.title)
                    .font(compact ? .subheadline.weight(.semibold) : .headline)
                Spacer()
                badge
            }
            if let balance, !compact {
                Text(settings.hideBalances ? Money.hiddenPlaceholder : balance.formatted())
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            Spacer(minLength: 0)
            Text(showsFullNumber ? card.formattedNumber : card.maskedNumber)
                .font(compact ? .callout.monospaced() : .title3.monospaced())
                .contentTransition(.interpolate)
            HStack(alignment: .bottom) {
                if !compact {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(card.holderName)
                            .font(.caption.weight(.medium))
                        Text(card.expiry)
                            .font(.caption.monospaced())
                            .opacity(0.8)
                    }
                }
                Spacer()
                NetworkLogo(network: card.network)
            }
        }
    }

    @ViewBuilder
    private var badge: some View {
        if card.isFrozen {
            Label("Заблокирована", systemImage: "snowflake")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.white.opacity(0.25), in: .capsule)
        } else if card.kind == .virtual {
            Text("Виртуальная")
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(.white.opacity(0.25), in: .capsule)
        } else {
            Image(systemName: "wave.3.right")
                .font(.headline)
                .opacity(card.isContactlessEnabled ? 1 : 0.3)
        }
    }

    private var decoration: some View {
        GeometryReader { proxy in
            ZStack(alignment: .topLeading) {
                Circle()
                    .fill(.white.opacity(0.08))
                    .frame(width: proxy.size.width * 0.9)
                    .offset(x: proxy.size.width * 0.45, y: -proxy.size.height * 0.35)
                Circle()
                    .fill(.white.opacity(0.06))
                    .frame(width: proxy.size.width * 0.6)
                    .offset(x: -proxy.size.width * 0.2, y: proxy.size.height * 0.55)
            }
        }
        .clipShape(.rect(cornerRadius: Theme.Radius.card, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// Логотип платёжной системы (стилизованный).
struct NetworkLogo: View {
    let network: Card.Network

    var body: some View {
        switch network {
        case .visa:
            Text("VISA")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .italic()
        case .mastercard:
            HStack(spacing: -10) {
                Circle().fill(Color.red.opacity(0.9)).frame(width: 26, height: 26)
                Circle().fill(Color.orange.opacity(0.9)).frame(width: 26, height: 26)
            }
        case .kortiMilli:
            Text("КОРТИ МИЛЛӢ")
                .font(.system(size: 11, weight: .heavy, design: .rounded))
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .overlay {
                    RoundedRectangle(cornerRadius: 4).stroke(.white.opacity(0.8), lineWidth: 1)
                }
        }
    }
}
