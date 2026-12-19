import Foundation
import SwiftUI
import UIKit

/// Экран блокировки: PIN-код или биометрия.
struct LockScreenView: View {
    @Environment(SessionManager.self) private var session
    @Environment(BankStore.self) private var store

    @State private var pin = ""
    @State private var message: String?
    @State private var errorTrigger = false
    @State private var successTrigger = false
    @State private var showSignOutConfirmation = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            VStack(spacing: Theme.Spacing.s) {
                InitialsAvatar(initials: store.profile?.initials ?? "KN", size: 72)
                Text(greeting)
                    .font(.title2.weight(.bold))
                Text(message ?? "Введите PIN-код")
                    .font(.subheadline)
                    .foregroundStyle(message == nil ? Color.secondary : Theme.danger)
                    .multilineTextAlignment(.center)
            }
            PINDots(count: pin.count, isError: errorTrigger)
            Spacer()
            PINPad(biometricsImage: session.canUseBiometrics ? session.biometrics.availableKind.systemImage : nil) { key in
                handle(key)
            }
            Button("Выйти из аккаунта") { showSignOutConfirmation = true }
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Theme.screenBackground)
        .sensoryFeedback(.error, trigger: errorTrigger)
        .sensoryFeedback(.success, trigger: successTrigger)
        .task {
            if session.canUseBiometrics {
                await unlockWithBiometrics()
            }
        }
        .confirmationDialog("Выйти из аккаунта?", isPresented: $showSignOutConfirmation, titleVisibility: .visible) {
            Button("Выйти", role: .destructive) { session.signOut() }
        } message: {
            Text("Для входа потребуется подтвердить номер телефона и создать новый PIN-код.")
        }
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        let part = switch hour {
        case 5..<12: "Доброе утро"
        case 12..<18: "Добрый день"
        case 18..<23: "Добрый вечер"
        default: "Доброй ночи"
        }
        if let name = store.profile?.firstName {
            return "\(part), \(name)"
        }
        return part
    }

    private func handle(_ key: PINPad.Key) {
        switch key {
        case .digit(let value):
            guard pin.count < 4 else { return }
            message = nil
            pin.append(String(value))
            if pin.count == 4 { verify() }
        case .delete:
            if !pin.isEmpty { pin.removeLast() }
        case .biometrics:
            Task { await unlockWithBiometrics() }
        case .empty:
            break
        }
    }

    private func verify() {
        switch session.unlock(with: pin) {
        case .success:
            successTrigger.toggle()
        case .failure(let attemptsLeft):
            message = "Неверный PIN. Осталось попыток: \(attemptsLeft)"
            errorTrigger.toggle()
        case .lockedOut:
            errorTrigger.toggle()
        }
        pin = ""
    }

    private func unlockWithBiometrics() async {
        if await session.unlockWithBiometrics() {
            successTrigger.toggle()
        }
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return LockScreenView()
        .environment(dependencies.session)
        .environment(dependencies.store)
}
