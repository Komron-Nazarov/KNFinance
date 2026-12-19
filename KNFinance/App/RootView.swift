import Foundation
import SwiftUI
import UIKit

/// Корневой экран: переключает сценарии сессии и защищает данные в переключателе приложений.
struct RootView: View {
    @Environment(SessionManager.self) private var session
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            switch session.phase {
            case .onboarding:
                OnboardingView()
                    .transition(.opacity)
            case .signIn:
                SignInView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            case .createPIN:
                CreatePINView()
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            case .locked:
                LockScreenView()
                    .transition(.opacity)
            case .unlocked:
                MainTabView()
                    .transition(.opacity.combined(with: .scale(scale: 0.98)))
            }

            if scenePhase != .active && session.phase == .unlocked {
                PrivacyShieldView()
                    .transition(.opacity)
            }
        }
        .animation(.smooth(duration: 0.35), value: session.phase)
        .animation(.easeInOut(duration: 0.2), value: scenePhase)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                session.didEnterBackground()
            case .active:
                session.didBecomeActive()
            default:
                break
            }
        }
        .onChange(of: session.phase) { _, newPhase in
            if newPhase == .signIn {
                store.reset()
                router.reset()
            }
        }
    }
}

/// Заслонка, скрывающая балансы в переключателе приложений.
struct PrivacyShieldView: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.ultraThickMaterial)
            VStack(spacing: Theme.Spacing.s) {
                Image(systemName: "lock.shield.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(Theme.brandGradient)
                Text("KN Finance")
                    .font(.title2.weight(.bold))
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return RootView()
        .environment(dependencies.settings)
        .environment(dependencies.session)
        .environment(dependencies.store)
        .environment(dependencies.router)
}
