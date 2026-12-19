import Foundation
import SwiftUI
import UIKit

/// Настройки приложения.
struct SettingsView: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section("Внешний вид") {
                Picker("Тема", selection: $settings.appearance) {
                    ForEach(AppSettings.Appearance.allCases) { Text($0.title).tag($0) }
                }
                Toggle("Скрывать балансы", isOn: $settings.hideBalances)
            }
            Section {
                Toggle("Push-уведомления", isOn: $settings.pushEnabled)
                Toggle("Уведомления об операциях", isOn: $settings.operationAlerts)
                    .disabled(!settings.pushEnabled)
            } header: {
                Text("Уведомления")
            } footer: {
                Text("Мы сообщаем о каждом списании и зачислении, а также о входах в приложение.")
            }
            Section("Язык") {
                Button("Изменить язык приложения") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
            }
            Section("О приложении") {
                Link(destination: URL(string: "https://github.com/Komron-Nazarov/KNFinance")!) {
                    Label("Исходный код", systemImage: "chevron.left.forwardslash.chevron.right")
                }
                LabeledContent("Версия", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0")
            }
        }
        .navigationTitle("Настройки")
    }
}

/// Настройки безопасности.
struct SecurityView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(SessionManager.self) private var session
    @State private var showChangePIN = false

    var body: some View {
        @Bindable var settings = settings
        Form {
            Section {
                let kind = session.biometrics.availableKind
                Toggle(isOn: Binding(
                    get: { settings.biometricsEnabled },
                    set: { newValue in
                        Task {
                            if newValue {
                                settings.biometricsEnabled = await session.biometrics.authenticate(reason: "Включить вход по биометрии")
                            } else {
                                settings.biometricsEnabled = false
                            }
                        }
                    }
                )) {
                    Label("Вход по \(kind.title)", systemImage: kind.systemImage)
                }
                .disabled(kind == .none)
                Picker("Автоблокировка", selection: $settings.autoLock) {
                    ForEach(AppSettings.AutoLock.allCases) { Text($0.title).tag($0) }
                }
                Button("Сменить PIN-код", systemImage: "key") { showChangePIN = true }
            } header: {
                Text("Вход в приложение")
            } footer: {
                Text("Приложение блокируется после сворачивания и скрывает данные в переключателе приложений.")
            }

            Section("Устройства") {
                LabeledContent {
                    Text("Сейчас").foregroundStyle(Theme.income)
                } label: {
                    Label("Этот iPhone", systemImage: "iphone")
                }
            }

            Section {
                Label("Сотрудники банка никогда не спрашивают PIN, CVV и коды из SMS", systemImage: "exclamationmark.shield")
                    .font(.subheadline)
            }
        }
        .navigationTitle("Безопасность")
        .sheet(isPresented: $showChangePIN) {
            ChangePINView()
        }
    }
}

/// Смена PIN-кода: текущий → новый → подтверждение.
struct ChangePINView: View {
    @Environment(SessionManager.self) private var session
    @Environment(\.dismiss) private var dismiss

    private enum Step {
        case current
        case new
        case confirm
    }

    @State private var step: Step = .current
    @State private var pin = ""
    @State private var newPIN = ""
    @State private var message: String?
    @State private var errorTrigger = false

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.xl) {
                Spacer()
                Text(title).font(.title2.weight(.bold))
                Text(message ?? " ")
                    .font(.subheadline)
                    .foregroundStyle(Theme.danger)
                PINDots(count: pin.count, isError: errorTrigger)
                Spacer()
                PINPad { key in handle(key) }
            }
            .padding(Theme.Spacing.xl)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена", role: .cancel) { dismiss() }
                }
            }
            .sensoryFeedback(.error, trigger: errorTrigger)
        }
    }

    private var title: String {
        switch step {
        case .current: "Текущий PIN-код"
        case .new: "Новый PIN-код"
        case .confirm: "Повторите новый PIN-код"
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
        default:
            break
        }
    }

    private func submit() {
        defer { pin = "" }
        switch step {
        case .current:
            switch session.pinService.verify(pin) {
            case .success: step = .new
            case .failure(let left): fail("Неверный PIN. Осталось попыток: \(left)")
            case .lockedOut: session.signOut(notice: "Превышено число попыток ввода PIN.")
            }
        case .new:
            guard Validators.isStrongPIN(pin) else { return fail("Слишком простой PIN") }
            newPIN = pin
            step = .confirm
        case .confirm:
            guard pin == newPIN else {
                step = .new
                return fail("PIN-коды не совпадают")
            }
            session.pinService.setPIN(newPIN)
            dismiss()
        }
    }

    private func fail(_ text: String) {
        message = text
        errorTrigger.toggle()
    }
}
