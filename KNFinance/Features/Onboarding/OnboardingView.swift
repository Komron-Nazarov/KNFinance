import Foundation
import SwiftUI
import UIKit

/// Приветственные экраны при первом запуске.
struct OnboardingView: View {
    @Environment(SessionManager.self) private var session
    @State private var page = 0

    private struct Page: Identifiable {
        let id: Int
        let symbol: String
        let title: String
        let text: String
    }

    private let pages = [
        Page(id: 0, symbol: "creditcard.and.123", title: "Все финансы в одном месте", text: "Счета, карты, депозиты и копилки — с понятной историей операций и аналитикой трат."),
        Page(id: 1, symbol: "arrow.left.arrow.right.circle", title: "Переводы за секунды", text: "По номеру телефона, на карту любого банка или между своими счетами — без комиссии внутри KN Finance."),
        Page(id: 2, symbol: "qrcode.viewfinder", title: "Платежи и QR", text: "Связь, интернет, коммунальные услуги и налоги. Сохраняйте шаблоны и платите по QR-коду."),
        Page(id: 3, symbol: "lock.shield", title: "Под надёжной защитой", text: "Face ID, PIN-код, шифрование и мгновенная блокировка карты прямо в приложении."),
    ]

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            TabView(selection: $page) {
                ForEach(pages) { item in
                    VStack(spacing: Theme.Spacing.xl) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 96, weight: .light))
                            .foregroundStyle(Theme.brandGradient)
                            .symbolEffect(.bounce, value: page == item.id)
                            .frame(height: 160)
                        Text(item.title)
                            .font(.largeTitle.weight(.bold))
                            .multilineTextAlignment(.center)
                        Text(item.text)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, Theme.Spacing.xl)
                    .tag(item.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            Button {
                if page < pages.count - 1 {
                    withAnimation { page += 1 }
                } else {
                    session.completeOnboarding()
                }
            } label: {
                Text(page < pages.count - 1 ? "Далее" : "Начать")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .padding(.horizontal, Theme.Spacing.xl)
            .accessibilityIdentifier("onboarding.next")

            Button("Пропустить") { session.completeOnboarding() }
                .foregroundStyle(.secondary)
                .opacity(page < pages.count - 1 ? 1 : 0)
                .accessibilityIdentifier("onboarding.skip")
        }
        .padding(.bottom, Theme.Spacing.l)
        .background(Theme.screenBackground)
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return OnboardingView()
        .environment(dependencies.session)
}
