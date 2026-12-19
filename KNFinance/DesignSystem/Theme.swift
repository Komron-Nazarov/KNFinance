import Foundation
import SwiftUI
import UIKit

/// Дизайн-токены приложения: отступы, радиусы, цвета и градиенты.
enum Theme {
    enum Spacing {
        static let xxs: CGFloat = 4
        static let xs: CGFloat = 8
        static let s: CGFloat = 12
        static let m: CGFloat = 16
        static let l: CGFloat = 20
        static let xl: CGFloat = 24
        static let xxl: CGFloat = 32
    }

    enum Radius {
        static let s: CGFloat = 12
        static let m: CGFloat = 18
        static let l: CGFloat = 24
        static let card: CGFloat = 22
    }

    /// Фирменный цвет KN Finance.
    static let brand = Color(red: 0.31, green: 0.27, blue: 0.90)
    static let brandSecondary = Color(red: 0.55, green: 0.36, blue: 0.96)
    static let income = Color(red: 0.13, green: 0.70, blue: 0.43)
    static let expense = Color.primary
    static let danger = Color(red: 0.92, green: 0.26, blue: 0.27)

    static let brandGradient = LinearGradient(
        colors: [brand, brandSecondary],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Фон экранов с мягким фирменным свечением.
    static var screenBackground: some View {
        ZStack {
            Color(.systemGroupedBackground)
            RadialGradient(
                colors: [brand.opacity(0.18), .clear],
                center: .topLeading,
                startRadius: 20,
                endRadius: 420
            )
            RadialGradient(
                colors: [brandSecondary.opacity(0.12), .clear],
                center: .topTrailing,
                startRadius: 10,
                endRadius: 360
            )
        }
        .ignoresSafeArea()
    }
}

extension Card.Design {
    var gradient: LinearGradient {
        let colors: [Color] = switch self {
        case .midnight: [Color(red: 0.08, green: 0.09, blue: 0.16), Color(red: 0.22, green: 0.20, blue: 0.42)]
        case .ocean: [Color(red: 0.02, green: 0.42, blue: 0.74), Color(red: 0.12, green: 0.78, blue: 0.86)]
        case .sunset: [Color(red: 0.96, green: 0.36, blue: 0.36), Color(red: 0.99, green: 0.65, blue: 0.27)]
        case .emerald: [Color(red: 0.04, green: 0.52, blue: 0.40), Color(red: 0.35, green: 0.82, blue: 0.58)]
        case .graphite: [Color(red: 0.25, green: 0.27, blue: 0.30), Color(red: 0.50, green: 0.53, blue: 0.57)]
        case .gold: [Color(red: 0.66, green: 0.50, blue: 0.20), Color(red: 0.93, green: 0.80, blue: 0.48)]
        }
        return LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    var title: String {
        switch self {
        case .midnight: "Полночь"
        case .ocean: "Океан"
        case .sunset: "Закат"
        case .emerald: "Изумруд"
        case .graphite: "Графит"
        case .gold: "Золото"
        }
    }
}

extension View {
    /// Карточка-контейнер в стиле Liquid Glass.
    func glassCard(cornerRadius: CGFloat = Theme.Radius.l, padding: CGFloat = Theme.Spacing.m) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular, in: .rect(cornerRadius: cornerRadius))
    }

    /// Сплошная карточка на системном фоне — для плотных списков.
    func surfaceCard(cornerRadius: CGFloat = Theme.Radius.l, padding: CGFloat = Theme.Spacing.m) -> some View {
        self
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: cornerRadius))
    }

    /// Скрывает чувствительные данные при включённом режиме приватности.
    func sensitive(_ hidden: Bool) -> some View {
        self
            .redacted(reason: hidden ? .privacy : [])
            .privacySensitive()
    }
}
