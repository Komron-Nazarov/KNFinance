import Foundation
import SwiftUI
import UIKit

/// Вход по номеру телефона с подтверждением кодом из SMS.
struct SignInView: View {
    @Environment(SessionManager.self) private var session
    @Environment(BankStore.self) private var store

    private enum Step {
        case phone
        case code
    }

    @State private var step: Step = .phone
    @State private var phone = ""
    @State private var code = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var resendSeconds = 0
    @State private var acceptedTerms = true
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: Theme.Spacing.xl) {
                    header
                    if let notice = session.signInNotice {
                        Label(notice, systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline)
                            .foregroundStyle(.orange)
                            .glassCard()
                    }
                    switch step {
                    case .phone: phoneStep
                    case .code: codeStep
                    }
                    if let errorMessage {
                        Text(errorMessage)
                            .font(.subheadline)
                            .foregroundStyle(Theme.danger)
                            .transition(.opacity)
                    }
                }
                .padding(Theme.Spacing.xl)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.screenBackground)
            .safeAreaInset(edge: .bottom) { primaryButton }
            .toolbar {
                if step == .code {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Назад", systemImage: "chevron.left") {
                            withAnimation { step = .phone; code = ""; errorMessage = nil }
                        }
                    }
                }
            }
            .onAppear { focused = true }
            .task(id: resendSeconds) {
                guard resendSeconds > 0 else { return }
                try? await Task.sleep(for: .seconds(1))
                resendSeconds -= 1
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.s) {
            Image(systemName: "building.columns.circle.fill")
                .font(.system(size: 56))
                .foregroundStyle(Theme.brandGradient)
            Text(step == .phone ? "Вход в KN Finance" : "Код из SMS")
                .font(.largeTitle.weight(.bold))
            Text(step == .phone
                 ? "Введите номер телефона, привязанный к вашему счёту."
                 : "Мы отправили код на \(PhoneFormatter.format(phone)). Демо-код: \(MockBankService.demoOTP)")
                .foregroundStyle(.secondary)
        }
    }

    private var phoneStep: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            HStack(spacing: Theme.Spacing.s) {
                Text("🇹🇯 +992")
                    .font(.title3.weight(.semibold))
                TextField("93 123 45 67", text: $phone)
                    .font(.title3.monospacedDigit())
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($focused)
                    .accessibilityIdentifier("signin.phone")
                    .onChange(of: phone) { _, newValue in
                        let formatted = PhoneFormatter.formatLocalInput(newValue)
                        if formatted != newValue { phone = formatted }
                    }
            }
            .glassCard()

            Toggle(isOn: $acceptedTerms) {
                Text("Я принимаю условия обслуживания и политику конфиденциальности")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .toggleStyle(.switch)
        }
    }

    private var codeStep: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.m) {
            OTPField(code: $code)
                .focused($focused)
                .onChange(of: code) { _, newValue in
                    if newValue.count == 6 { Task { await verify() } }
                }
            Button(resendSeconds > 0 ? "Отправить повторно через \(resendSeconds) с" : "Отправить код повторно") {
                Task { await requestCode() }
            }
            .disabled(resendSeconds > 0 || isLoading)
            .font(.subheadline)
        }
    }

    private var primaryButton: some View {
        Button {
            Task {
                switch step {
                case .phone: await requestCode()
                case .code: await verify()
                }
            }
        } label: {
            ZStack {
                Text(step == .phone ? "Получить код" : "Подтвердить")
                    .opacity(isLoading ? 0 : 1)
                if isLoading { ProgressView().tint(.white) }
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .disabled(!canContinue || isLoading)
        .padding(Theme.Spacing.xl)
        .accessibilityIdentifier("signin.continue")
    }

    private var canContinue: Bool {
        switch step {
        case .phone: Validators.isValidPhone(phone) && acceptedTerms
        case .code: code.count == 6
        }
    }

    private func requestCode() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            try await store.service.requestOTP(phone: phone)
            withAnimation { step = .code }
            resendSeconds = 59
            focused = true
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func verify() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        do {
            _ = try await store.service.verifyOTP(phone: phone, code: code)
            session.didVerifyPhone()
        } catch {
            errorMessage = error.localizedDescription
            code = ""
        }
    }
}

/// Поле ввода одноразового кода из 6 цифр с автоподстановкой из SMS.
struct OTPField: View {
    @Binding var code: String
    var length = 6

    var body: some View {
        ZStack {
            TextField("", text: $code)
                .keyboardType(.numberPad)
                .textContentType(.oneTimeCode)
                .foregroundStyle(.clear)
                .tint(.clear)
                .accessibilityIdentifier("signin.otp")
                .onChange(of: code) { _, newValue in
                    let filtered = String(newValue.filter(\.isWholeNumber).prefix(length))
                    if filtered != newValue { code = filtered }
                }
            HStack(spacing: Theme.Spacing.xs) {
                ForEach(0..<length, id: \.self) { index in
                    let characters = Array(code)
                    Text(index < characters.count ? String(characters[index]) : "")
                        .font(.title.monospacedDigit().weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .glassEffect(.regular, in: .rect(cornerRadius: Theme.Radius.s))
                        .overlay {
                            RoundedRectangle(cornerRadius: Theme.Radius.s)
                                .stroke(index == characters.count ? Theme.brand : .clear, lineWidth: 2)
                        }
                }
            }
            .allowsHitTesting(false)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Код из SMS")
    }
}

#Preview {
    let dependencies = AppDependencies.preview()
    return SignInView()
        .environment(dependencies.session)
        .environment(dependencies.store)
}
