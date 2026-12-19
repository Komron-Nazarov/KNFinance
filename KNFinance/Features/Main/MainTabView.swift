import Foundation
import SwiftUI
import UIKit

/// Основной интерфейс после входа.
struct MainTabView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        @Bindable var router = router
        TabView(selection: $router.selectedTab) {
            Tab("Главная", systemImage: "house.fill", value: AppTab.home) {
                NavigationStack(path: $router.homePath) {
                    HomeView().withAppRoutes()
                }
            }
            Tab("Платежи", systemImage: "creditcard.fill", value: AppTab.payments) {
                NavigationStack(path: $router.paymentsPath) {
                    PaymentsView().withAppRoutes()
                }
            }
            Tab("История", systemImage: "clock.arrow.circlepath", value: AppTab.history) {
                NavigationStack(path: $router.historyPath) {
                    HistoryView().withAppRoutes()
                }
            }
            Tab("Чат", systemImage: "bubble.left.and.bubble.right.fill", value: AppTab.chat) {
                NavigationStack {
                    SupportChatView()
                }
            }
            Tab("Профиль", systemImage: "person.crop.circle.fill", value: AppTab.profile) {
                NavigationStack(path: $router.profilePath) {
                    ProfileView().withAppRoutes()
                }
            }
            .badge(store.unreadNotificationsCount)
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .sheet(item: $router.sheet) { sheet in
            sheetContent(sheet)
        }
        .task { await store.loadIfNeeded() }
    }

    @ViewBuilder
    private func sheetContent(_ sheet: SheetRoute) -> some View {
        switch sheet {
        case .transfer(let preset):
            TransferView(preset: preset)
        case .payment(let providerID, let templateID):
            PaymentFormView(providerID: providerID, templateID: templateID)
        case .qrScanner:
            QRPaymentView()
        case .exchange:
            ExchangeView()
        case .topUpGoal(let goalID):
            GoalTopUpView(goalID: goalID)
        case .newGoal:
            NewGoalView()
        case .issueCard:
            IssueCardView()
        }
    }
}

extension View {
    /// Регистрирует все экраны навигации приложения.
    func withAppRoutes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .account(let id): AccountDetailView(accountID: id)
            case .card(let id): CardDetailView(cardID: id)
            case .transaction(let id): TransactionDetailView(transactionID: id)
            case .analytics: AnalyticsView()
            case .goals: GoalsView()
            case .rates: RatesView()
            case .notifications: NotificationsView()
            case .settings: SettingsView()
            case .security: SecurityView()
            case .support: SupportChatView()
            case .templates: TemplatesView()
            }
        }
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return MainTabView()
        .environment(dependencies.settings)
        .environment(dependencies.session)
        .environment(dependencies.store)
        .environment(dependencies.router)
}
