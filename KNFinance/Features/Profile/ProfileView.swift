import Foundation
import SwiftUI
import UIKit

/// Профиль клиента и вход в настройки.
struct ProfileView: View {
    @Environment(BankStore.self) private var store
    @Environment(SessionManager.self) private var session
    @State private var showSignOut = false

    var body: some View {
        List {
            if let profile = store.profile {
                Section {
                    HStack(spacing: Theme.Spacing.m) {
                        InitialsAvatar(initials: profile.initials, size: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(profile.fullName).font(.title3.weight(.semibold))
                            Text(PhoneFormatter.format(profile.phone)).foregroundStyle(.secondary)
                            Label(profile.tier.title, systemImage: "crown.fill")
                                .font(.caption.weight(.semibold))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Theme.brandGradient, in: .capsule)
                                .foregroundStyle(.white)
                        }
                    }
                    .padding(.vertical, 6)
                    LabeledContent("Клиент с", value: profile.customerSince.formatted(.dateTime.month(.wide).year()))
                    LabeledContent("Email", value: profile.email)
                }
            }

            Section {
                NavigationLink(value: Route.notifications) {
                    Label("Уведомления", systemImage: "bell.badge")
                        .badge(store.unreadNotificationsCount)
                }
                NavigationLink(value: Route.goals) { Label("Цели и копилки", systemImage: "target") }
                NavigationLink(value: Route.analytics) { Label("Аналитика трат", systemImage: "chart.pie") }
                NavigationLink(value: Route.rates) { Label("Курсы валют", systemImage: "dollarsign.circle") }
                NavigationLink(value: Route.templates) { Label("Шаблоны платежей", systemImage: "doc.on.doc") }
            }

            Section {
                NavigationLink(value: Route.security) { Label("Безопасность", systemImage: "lock.shield") }
                NavigationLink(value: Route.settings) { Label("Настройки", systemImage: "gearshape") }
                NavigationLink(value: Route.support) { Label("Поддержка 24/7", systemImage: "questionmark.bubble") }
            }

            Section {
                Button("Заблокировать приложение", systemImage: "lock") { session.lock() }
                Button("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
                    showSignOut = true
                }
            } footer: {
                Text(versionText)
                    .frame(maxWidth: .infinity)
                    .padding(.top, Theme.Spacing.m)
            }
        }
        .navigationTitle("Профиль")
        .confirmationDialog("Выйти из аккаунта?", isPresented: $showSignOut, titleVisibility: .visible) {
            Button("Выйти", role: .destructive) { session.signOut() }
        }
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "KN Finance \(version) (\(build))\nЛицензия НБТ № 0000 · Вклады застрахованы"
    }
}
