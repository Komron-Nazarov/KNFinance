import Foundation
import SwiftUI
import UIKit

/// Главный экран: баланс, быстрые действия, карты, счета, цели и последние операции.
struct HomeView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router

    var body: some View {
        Group {
            switch store.loadState {
            case .failed(let message) where store.accounts.isEmpty:
                ContentUnavailableView {
                    Label("Не удалось загрузить данные", systemImage: "wifi.exclamationmark")
                } description: {
                    Text(message)
                } actions: {
                    Button("Повторить") { Task { await store.load() } }
                        .buttonStyle(.glassProminent)
                }
            case .idle, .loading:
                if store.accounts.isEmpty {
                    content.redacted(reason: .placeholder).disabled(true)
                } else {
                    content
                }
            default:
                content
            }
        }
        .background(Theme.screenBackground)
        .navigationTitle(greeting)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbar }
        .refreshable { await store.load() }
    }

    private var greeting: String {
        guard let name = store.profile?.firstName else { return "KN Finance" }
        return "Привет, \(name)"
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                router.selectedTab = .profile
            } label: {
                InitialsAvatar(initials: store.profile?.initials ?? "KN", size: 32)
            }
            .accessibilityLabel("Профиль")
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button {
                withAnimation(.snappy) { settings.hideBalances.toggle() }
            } label: {
                Image(systemName: settings.hideBalances ? "eye.slash" : "eye")
                    .contentTransition(.symbolEffect(.replace))
            }
            .accessibilityLabel(settings.hideBalances ? "Показать балансы" : "Скрыть балансы")
            .accessibilityIdentifier("home.toggleBalance")

            NavigationLink(value: Route.notifications) {
                Image(systemName: store.unreadNotificationsCount > 0 ? "bell.badge" : "bell")
                    .symbolRenderingMode(.multicolor)
            }
            .accessibilityLabel("Уведомления: \(store.unreadNotificationsCount) новых")
        }
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                BalanceHeader()
                quickActions
                cardsSection
                accountsSection
                FavoriteContactsStrip()
                SpendingSummaryCard()
                goalsSection
                recentSection
                RatesMiniCard()
            }
            .padding(.horizontal, Theme.Spacing.m)
            .padding(.bottom, Theme.Spacing.xxl)
        }
        .scrollIndicators(.hidden)
    }

    private var quickActions: some View {
        GlassEffectContainer(spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.s) {
                QuickActionButton(title: "Перевести", systemImage: "arrow.up.right") {
                    router.present(.transfer(TransferPreset()))
                }
                .accessibilityIdentifier("home.transfer")
                QuickActionButton(title: "Оплатить", systemImage: "doc.text") {
                    router.present(.payment(providerID: nil, templateID: nil))
                }
                QuickActionButton(title: "QR", systemImage: "qrcode.viewfinder") {
                    router.present(.qrScanner)
                }
                QuickActionButton(title: "Обмен", systemImage: "dollarsign.arrow.circlepath") {
                    router.present(.exchange)
                }
            }
        }
    }

    private var cardsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionHeader("Карты") {
                Button("Новая", systemImage: "plus") { router.present(.issueCard) }
            }
            ScrollView(.horizontal) {
                LazyHStack(spacing: Theme.Spacing.s) {
                    ForEach(store.cards) { card in
                        NavigationLink(value: Route.card(card.id)) {
                            BankCardView(card: card, balance: store.account(id: card.accountID)?.balance)
                                .frame(width: 300)
                        }
                        .buttonStyle(.plain)
                        .scrollTransition(axis: .horizontal) { content, phase in
                            content
                                .scaleEffect(phase.isIdentity ? 1 : 0.94)
                                .opacity(phase.isIdentity ? 1 : 0.8)
                        }
                    }
                }
                .scrollTargetLayout()
                .padding(.vertical, Theme.Spacing.s)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
            .scrollClipDisabled()
        }
    }

    private var accountsSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionHeader("Счета")
            VStack(spacing: 0) {
                ForEach(store.accounts) { account in
                    NavigationLink(value: Route.account(account.id)) {
                        AccountRow(account: account)
                    }
                    .buttonStyle(.plain)
                    if account.id != store.accounts.last?.id {
                        Divider().padding(.leading, 60)
                    }
                }
            }
            .glassCard(padding: Theme.Spacing.s)
        }
    }

    @ViewBuilder
    private var goalsSection: some View {
        if !store.goals.isEmpty {
            VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                SectionHeader("Цели") {
                    NavigationLink("Все", value: Route.goals)
                }
                ScrollView(.horizontal) {
                    HStack(spacing: Theme.Spacing.s) {
                        ForEach(store.goals) { goal in
                            GoalTile(goal: goal)
                                .frame(width: 170)
                                .onTapGesture { router.present(.topUpGoal(goal.id)) }
                        }
                        Button { router.present(.newGoal) } label: {
                            VStack(spacing: Theme.Spacing.xs) {
                                Image(systemName: "plus.circle.fill").font(.title)
                                Text("Новая цель").font(.subheadline.weight(.medium))
                            }
                            .frame(width: 120, height: 128)
                            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: Theme.Radius.l))
                        }
                        .buttonStyle(.plain)
                        .foregroundStyle(Theme.brand)
                    }
                }
                .scrollIndicators(.hidden)
                .scrollClipDisabled()
            }
        }
    }

    private var recentSection: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            SectionHeader("Последние операции") {
                Button("Все") { router.selectedTab = .history }
            }
            VStack(spacing: 0) {
                ForEach(store.transactions.prefix(6)) { transaction in
                    NavigationLink(value: Route.transaction(transaction.id)) {
                        TransactionRow(transaction: transaction)
                    }
                    .buttonStyle(.plain)
                }
            }
            .glassCard(padding: Theme.Spacing.s)
        }
    }
}

/// Итоговый баланс по всем счетам.
struct BalanceHeader: View {
    @Environment(BankStore.self) private var store
    @Environment(AppSettings.self) private var settings

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            Text("Всего на счетах")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            MoneyText(money: store.totalBalance, font: .system(size: 40, weight: .bold, design: .rounded))
                .onTapGesture {
                    withAnimation(.snappy) { settings.hideBalances.toggle() }
                }
                .accessibilityIdentifier("home.totalBalance")
            if let updated = store.lastUpdated {
                Text("Обновлено \(updated.formatted(.relative(presentation: .named)))")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.top, Theme.Spacing.s)
    }
}

/// Строка счёта.
struct AccountRow: View {
    let account: Account

    var body: some View {
        HStack(spacing: Theme.Spacing.s) {
            CategoryIcon(systemImage: account.kind.systemImage, color: account.kind == .credit ? .orange : Theme.brand)
            VStack(alignment: .leading, spacing: 2) {
                Text(account.name)
                    .font(.body.weight(.medium))
                HStack(spacing: 4) {
                    Text(account.kind.title)
                    if let rate = account.interestRate, account.kind != .credit {
                        Text("· \(rate.formatted())%")
                            .foregroundStyle(Theme.income)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                MoneyText(money: account.balance, font: .body.weight(.semibold))
                Text(account.currency.flag + " " + account.maskedNumber)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 6)
        .contentShape(.rect)
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return NavigationStack { HomeView() }
        .environment(dependencies.settings)
        .environment(dependencies.store)
        .environment(dependencies.router)
}
