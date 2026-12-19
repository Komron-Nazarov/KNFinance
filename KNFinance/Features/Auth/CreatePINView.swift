import Foundation
import SwiftUI
import UIKit

/// Создание PIN-кода для быстрого входа и предложение включить биометрию.
struct CreatePINView: View {
    @Environment(SessionManager.self) private var session

    private enum Step {
        case create
        case confirm
        case biometrics
    }

    @State private var step: Step = .create
    @State private var pin = ""
    @State private var firstPIN = ""
    @State private var message: String?
    @State private var errorTrigger = false

    var body: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Spacer()
            if step == .biometrics {
                biometricsOffer
            } else {
                pinEntry
            }
            Spacer()
        }
        .padding(Theme.Spacing.xl)
        .frame(maxWidth: .infinity)
        .background(Theme.screenBackground)
        .sensoryFeedback(.error, trigger: errorTrigger)
    }

    private var pinEntry: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Image(systemName: "lock.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.brandGradient)
            VStack(spacing: Theme.Spacing.xs) {
                Text(step == .create ? "Придумайте PIN-код" : "Повторите PIN-код")
                    .font(.title2.weight(.bold))
                Text(message ?? "4 цифры для быстрого входа в приложение")
                    .font(.subheadline)
                    .foregroundStyle(message == nil ? Color.secondary : Theme.danger)
                    .multilineTextAlignment(.center)
            }
            PINDots(count: pin.count, isError: errorTrigger)
            PINPad { key in handle(key) }
        }
    }

    private var biometricsOffer: some View {
        VStack(spacing: Theme.Spacing.xl) {
            Image(systemName: session.biometrics.availableKind.systemImage)
                .font(.system(size: 72))
                .foregroundStyle(Theme.brandGradient)
            Text("Входить по \(session.biometrics.availableKind.title)?")
                .font(.title2.weight(.bold))
                .multilineTextAlignment(.center)
            Text("Это быстрее и безопаснее, чем вводить PIN-код каждый раз.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            VStack(spacing: Theme.Spacing.s) {
                Button {
                    Task {
                        let success = await session.biometrics.authenticate(reason: "Включить вход по биометрии")
                        session.createPIN(firstPIN, enableBiometrics: success)
                    }
                } label: {
                    Text("Включить").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .controlSize(.large)
                Button("Не сейчас") {
                    session.createPIN(firstPIN, enableBiometrics: false)
                }
                .padding(.vertical, Theme.Spacing.xs)
            }
        }
    }

    private func handle(_ key: PINPad.Key) {
        switch key {
        case .digit(let value):
            guard pin.count < 4 else { return }
            message = nil
            pin.append(String(value))
            if pin.count == 4 { submit() }
        case .delete:
            if !pin.isEmpty { pin.removeLast() }
        case .biometrics, .empty:
            break
        }
    }

    private func submit() {
        switch step {
        case .create:
            guard Validators.isStrongPIN(pin) else {
                fail("Слишком простой PIN. Не используйте одинаковые или последовательные цифры")
                return
            }
            firstPIN = pin
            pin = ""
            withAnimation { step = .confirm }
        case .confirm:
            guard pin == firstPIN else {
                fail("PIN-коды не совпадают. Попробуйте снова")
                withAnimation { step = .create }
                firstPIN = ""
                return
            }
            if session.biometrics.isAvailable {
                withAnimation { step = .biometrics }
            } else {
                session.createPIN(firstPIN, enableBiometrics: false)
            }
        case .biometrics:
            break
        }
    }

    private func fail(_ text: String) {
        message = text
        pin = ""
        errorTrigger.toggle()
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return CreatePINView()
        .environment(dependencies.session)
}
