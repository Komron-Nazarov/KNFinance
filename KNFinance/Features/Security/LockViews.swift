//
//  LockViews.swift
//  KNFinance
//
//  Created by Komron Nazarov on 19/12/26.
//

import Foundation
import SwiftUI

/// Индикатор введённых цифр: четыре точки, заполненная вспыхивает красным.
struct PINDots: View {
  let count: Int
  var failed = 0
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    HStack(spacing: 20) {
      ForEach(0..<4, id: \.self) { index in
        let filled = index < count
        Circle()
          .fill(filled ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Color.clear))
          .overlay(Circle().strokeBorder(filled ? Color.clear : Color.primary.opacity(0.3), lineWidth: 1.5))
          .frame(width: 14, height: 14)
          .scaleEffect(filled && !reduce ? 1.15 : 1)
          .shadow(color: filled ? Ink.red.opacity(0.55) : .clear, radius: 6)
          .animation(reduce ? nil : .spring(response: 0.2, dampingFraction: 0.5), value: count)
      }
    }
    .frame(height: 20)
    .keyframeAnimator(initialValue: 0.0, trigger: failed) { [reduce] content, offset in
      content.offset(x: reduce ? 0 : offset)
    } keyframes: { _ in
      KeyframeTrack {
        LinearKeyframe(-12, duration: 0.06)
        LinearKeyframe(10, duration: 0.07)
        LinearKeyframe(-6, duration: 0.07)
        LinearKeyframe(0, duration: 0.08)
      }
    }
    .accessibilityElement()
    .accessibilityLabel("Введено цифр: \(count) из 4")
  }
}

/// Клавиатура PIN: привычная сетка 3×4 с крупными зонами нажатия.
/// Клавиши без лишних рамок, при нажатии вспыхивают фирменным красным.
struct PINPad: View {
  var biometry: AppLock.Biometry? = nil
  let digit: (Int) -> Void
  let delete: () -> Void
  var biometrics: () -> Void = {}
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var tick = 0

  private let key: CGFloat = 76
  private let rows = [[1, 2, 3], [4, 5, 6], [7, 8, 9]]

  var body: some View {
    Grid(horizontalSpacing: 26, verticalSpacing: 16) {
      ForEach(rows, id: \.self) { row in
        GridRow { ForEach(row, id: \.self) { keyButton($0) } }
      }
      GridRow {
        if let biometry, biometry != .none {
          Button(action: biometrics) {
            Image(systemName: biometry.symbol).font(.system(size: 26, weight: .light))
              .frame(width: key, height: key).contentShape(Circle())
          }
          .buttonStyle(PressScaleStyle())
          .foregroundStyle(Color.primary)
          .accessibilityLabel("Войти по \(biometry.title)")
        } else {
          Color.clear.frame(width: key, height: key)
        }
        keyButton(0)
        Button {
          tick += 1
          delete()
        } label: {
          Image(systemName: "delete.left").font(.system(size: 22, weight: .light))
            .frame(width: key, height: key).contentShape(Circle())
        }
        .buttonStyle(PressScaleStyle())
        .keyboardShortcut(.delete, modifiers: [])
        .accessibilityLabel("Стереть")
      }
    }
    .foregroundStyle(Color.primary)
    .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: tick)
  }

  private func keyButton(_ value: Int) -> some View {
    Button {
      tick += 1
      digit(value)
    } label: {
      Text(String(value))
        .font(.system(size: 32, weight: .light, design: .rounded))
        .frame(width: key, height: key)
        .contentShape(Circle())
    }
    .buttonStyle(PINKeyStyle(reduce: reduce))
    .keyboardShortcut(KeyEquivalent(Character(String(value))), modifiers: [])
    .accessibilityLabel(String(value))
    .accessibilityIdentifier("pin.\(value)")
  }
}

/// Клавиша PIN: мягкая подложка, при нажатии мгновенно заливается красным.
private struct PINKeyStyle: ButtonStyle {
  let reduce: Bool
  func makeBody(configuration: Configuration) -> some View {
    let down = configuration.isPressed
    configuration.label
      .foregroundStyle(down ? Color.white : Color.primary)
      .background {
        Circle().fill(down ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Color.primary.opacity(0.06)))
          .shadow(color: down ? Ink.red.opacity(0.45) : .clear, radius: 12)
      }
      .scaleEffect(down && !reduce ? 0.92 : 1)
      .animation(reduce ? nil : .spring(response: 0.18, dampingFraction: 0.7), value: down)
  }
}

/// Экран блокировки приложения.
struct LockScreen: View {
  let lock: AppLock
  let name: String
  /// Face ID запрашивается только когда экран действительно виден (после заставки).
  var ready = true
  /// PIN сброшен после подтверждения личности: приложение предлагает задать новый.
  var onReset: () -> Void = {}
  @State private var recovering = false
  @State private var pin = ""
  @State private var message: String?
  @State private var failed = 0
  @State private var success = 0

  var body: some View {
    VStack(spacing: 22) {
      Spacer()
      VStack(spacing: 8) {
        Text("ДОБРО ПОЖАЛОВАТЬ").font(.caption2.weight(.semibold)).tracking(2.2)
          .foregroundStyle(Ink.secondary)
        Text(name).font(.system(.largeTitle, design: .default, weight: .bold))
        Text(message ?? "Введите PIN-код")
          .font(.subheadline)
          .foregroundStyle(message == nil ? Ink.secondary : Ink.warning)
          .multilineTextAlignment(.center)
          .contentTransition(.opacity)
      }
      PINDots(count: pin.count, failed: failed)
      Spacer()
      PINPad(
        biometry: lock.canUseBiometrics ? lock.biometry : nil,
        digit: enter, delete: { if !pin.isEmpty { pin.removeLast() } },
        biometrics: { Task { await lock.unlockWithBiometrics() } })
      Button("Забыли PIN-код?") { recovering = true }
        .font(.subheadline.weight(.medium)).foregroundStyle(Color.primary)
        .accessibilityIdentifier("lock.forgot")
      Spacer(minLength: 12)
      AuthorLine()
    }
    .padding(24)
    .sheet(isPresented: $recovering) {
      PINRecovery(lock: lock) {
        recovering = false
        lock.disable()
        onReset()
      }
      .presentationDetents([.large])
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background {
      ZStack {
        Ink.background
        RadialGradient(colors: [Ink.lockGlow, .clear], center: .top,
                       startRadius: 0, endRadius: 420)
      }.ignoresSafeArea()
    }
    .sensoryFeedback(.error, trigger: failed)
    .sensoryFeedback(.success, trigger: success)
    .task(id: ready) { if ready { await lock.unlockWithBiometrics() } }
    .accessibilityIdentifier("lockScreen")
  }

  private func enter(_ value: Int) {
    guard pin.count < 4 else { return }
    message = nil
    pin.append(String(value))
    guard pin.count == 4 else { return }
    message = lock.verify(pin).message
    if message == nil { success += 1 } else { failed += 1 }
    pin = ""
  }
}

/// Подтверждение перевода, оплаты или показа реквизитов PIN-кодом.
struct PINPrompt: View {
  let lock: AppLock
  let reason: String
  @State private var pin = ""
  @State private var message: String?
  @State private var failed = 0

  var body: some View {
    VStack(spacing: 22) {
      HStack {
        Button("Отмена") { lock.finishRequest(false) }
          .font(.body.weight(.medium)).frame(minHeight: 44).contentShape(Rectangle())
          .accessibilityIdentifier("prompt.cancel")
        Spacer()
      }
      Spacer()
      VStack(spacing: 8) {
        Text("Введите PIN-код").font(.title2.weight(.bold))
        Text(message ?? reason)
          .font(.subheadline).foregroundStyle(message == nil ? Ink.secondary : Ink.warning)
          .multilineTextAlignment(.center)
      }
      PINDots(count: pin.count, failed: failed)
      Spacer()
      PINPad(digit: enter, delete: { if !pin.isEmpty { pin.removeLast() } })
      Spacer(minLength: 12)
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Ink.background.ignoresSafeArea())
    .sensoryFeedback(.error, trigger: failed)
    .accessibilityElement(children: .contain).accessibilityIdentifier("pinPrompt")
  }

  private func enter(_ value: Int) {
    guard pin.count < 4 else { return }
    message = nil
    pin.append(String(value))
    guard pin.count == 4 else { return }
    message = lock.verify(pin).message
    pin = ""
    if message == nil { lock.finishRequest(true) } else { failed += 1 }
  }
}

/// Создание или смена PIN-кода.
struct PINSetup: View {
  let lock: AppLock
  /// Первый запуск: экран предлагает защиту и позволяет отложить её.
  var onboarding = false
  @Environment(\.dismiss) private var dismiss
  @State private var first: String?
  @State private var pin = ""
  @State private var message: String?
  @State private var failed = 0
  @State private var biometrics = true

  var body: some View {
    NavigationStack {
      VStack(spacing: 24) {
        Spacer()
        if onboarding && first == nil {
          Image(systemName: "lock.shield.fill")
            .font(.largeTitle).foregroundStyle(Ink.platinum)
            .symbolEffect(.bounce, value: failed)
            .accessibilityHidden(true)
        }
        Text(first == nil ? (onboarding ? "Защитите вход" : "Придумайте PIN-код") : "Повторите PIN-код")
          .font(.title2.weight(.bold))
        Text(message ?? (onboarding && first == nil
          ? "Придумайте 4 цифры. Они понадобятся при каждом входе в KNFinance."
          : "4 цифры для входа в приложение"))
          .font(.subheadline).foregroundStyle(message == nil ? Ink.secondary : Ink.warning)
          .multilineTextAlignment(.center)
        PINDots(count: pin.count, failed: failed)
        if lock.biometry != .none {
          Toggle("Входить по \(lock.biometry.title)", isOn: $biometrics)
            .tint(Ink.positive).padding(.horizontal, 24)
        }
        Spacer()
        PINPad(digit: enter, delete: { if !pin.isEmpty { pin.removeLast() } })
        Spacer(minLength: 12)
      }
      .padding(24)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Ink.background.ignoresSafeArea())
      .sensoryFeedback(.error, trigger: failed)
      .navigationTitle("PIN-код").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          if onboarding {
            Button("Позже") { dismiss() }
          } else {
            BankBackButton(title: "Отмена") { dismiss() }
          }
        }
      }
    }
  }

  private func enter(_ value: Int) {
    guard pin.count < 4 else { return }
    message = nil
    pin.append(String(value))
    guard pin.count == 4 else { return }
    defer { pin = "" }
    guard let first else {
      if AppLock.isAcceptable(pin) {
        self.first = pin
      } else {
        message = "Слишком простой PIN. Не используйте одинаковые и идущие подряд цифры."
        failed += 1
      }
      return
    }
    guard pin == first else {
      self.first = nil
      message = "PIN-коды не совпали. Попробуйте ещё раз."
      failed += 1
      return
    }
    guard lock.enable(pin: pin, biometrics: biometrics && lock.biometry != .none) else {
      self.first = nil
      message = "Не удалось сохранить PIN-код на iPhone. Попробуйте ещё раз."
      failed += 1
      return
    }
    dismiss()
  }
}

/// Раздел «Безопасность» в профиле.
struct SecuritySettings: View {
  let lock: AppLock
  @State private var settingUp = false

  var body: some View {
    @Bindable var lock = lock
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        SectionTitle("Вход")
        VStack(spacing: 0) {
          ToggleRow(title: "Вход по PIN-коду", symbol: "lock.shield",
                    isOn: Binding(get: { lock.isEnabled }, set: { $0 ? (settingUp = true) : turnOff() }))
            .accessibilityIdentifier("security.pin")
          if lock.isEnabled {
            if lock.biometry != .none {
              RowDivider()
              ToggleRow(title: "Вход по \(lock.biometry.title)", symbol: lock.biometry.symbol,
                        isOn: $lock.biometricsEnabled)
            }
            RowDivider()
            HStack(spacing: 14) {
              MarkBadge(symbol: "timer", size: 36)
              Text("Автоблокировка").font(.subheadline.weight(.semibold))
              Spacer(minLength: 4)
              Picker("Автоблокировка", selection: $lock.autoLockAfter) {
                ForEach(AppLock.autoLockOptions, id: \.self) { seconds in
                  Text(seconds == 0 ? "Сразу" : seconds < 60 ? "Через \(seconds) с" : "Через \(seconds / 60) мин")
                    .tag(seconds)
                }
              }
              .labelsHidden().pickerStyle(.menu)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
            RowDivider()
            Button {
              Task { if await lock.confirm(reason: "Смена PIN-кода") { settingUp = true } }
            } label: {
              HStack(spacing: 14) {
                MarkBadge(symbol: "key", size: 36)
                Text("Сменить PIN-код").font(.subheadline.weight(.semibold))
                Spacer(minLength: 4)
                Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary).accessibilityHidden(true)
              }
              .padding(.horizontal, 14).padding(.vertical, 10).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
          }
        }
        .card(Radius.panel)
        Text("PIN-код хранится в Keychain в виде солёного хеша и не покидает устройство. После пяти неверных попыток ввод блокируется, и каждая следующая пауза длиннее.")
          .font(.footnote).foregroundStyle(Ink.secondary)

        SectionTitle("Что защищено")
        VStack(spacing: 0) {
          protection("Приложение скрывает данные в переключателе приложений.", "eye.slash")
          RowDivider()
          protection("Переводы, оплата и реквизиты карты открываются после подтверждения владельца.", "creditcard")
        }
        .card(Radius.panel)
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .background(Ink.background)
    .navigationTitle("Безопасность")
    .sheet(isPresented: $settingUp) { PINSetup(lock: lock) }
  }

  private func protection(_ text: String, _ symbol: String) -> some View {
    HStack(spacing: 14) {
      MarkBadge(symbol: symbol, size: 36)
      Text(text).font(.subheadline).foregroundStyle(Ink.secondary)
      Spacer(minLength: 0)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
  }

  private func turnOff() {
    Task { if await lock.confirm(reason: "Отключение входа по PIN-коду") { lock.disable() } }
  }
}

/// Заслонка, скрывающая балансы в переключателе приложений.
struct PrivacyShield: View {
  var body: some View {
    ZStack {
      Rectangle().fill(.ultraThickMaterial)
      Color.white
        .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
        .frame(width: 84, height: 84)
        .colorMultiply(Ink.red)
    }
    .ignoresSafeArea()
    .accessibilityHidden(true)
  }
}


/// Восстановление доступа, если PIN забыт: подтверждение по Face ID или код-паролю iPhone,
/// затем приложение предлагает придумать новый PIN. Данные на устройстве сохраняются.
struct PINRecovery: View {
  /// Имитация SMS-кода нужна только для показа: код виден на экране и ничего не защищает.
  #if DEBUG
    private static let demoCodeAvailable = true
  #else
    private static let demoCodeAvailable = false
  #endif

  let lock: AppLock
  let verified: () -> Void
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var code = ""
  @State private var sent: String?
  @State private var failed = 0
  @State private var message: String?
  @State private var seconds = 0

  /// Номер берётся из профиля; в демо он фиксированный и частично скрыт.
  private let maskedPhone = "+992 ••• •• 14 40"

  var body: some View {
    NavigationStack {
      VStack(spacing: 22) {
        Image(systemName: "key.viewfinder").font(.largeTitle.weight(.light)).foregroundStyle(Ink.platinum).accessibilityHidden(true)
          .padding(.top, 12)
        Text(sent == nil ? "Сброс PIN-кода" : "Введите код из SMS").font(.title2.weight(.bold))
        Text(message ?? (sent == nil
          ? "Подтвердите, что это вы. История и карты останутся на месте, нужно будет только придумать новый PIN."
          : "Отправили 4 цифры на \(maskedPhone)"))
          .font(.subheadline).foregroundStyle(message == nil ? Ink.secondary : Ink.warning)
          .multilineTextAlignment(.center).padding(.horizontal, 8)
        if sent == nil {
          VStack(spacing: 10) {
            if lock.canVerifyOwner {
              Button {
                Task {
                  if await lock.authenticateOwner(reason: "Сброс PIN-кода KNFinance") { verified() }
                }
              } label: {
                Label(
                  lock.biometry == .none ? "Подтвердить код-паролем iPhone" : "Подтвердить по \(lock.biometry.title)",
                  systemImage: lock.biometry.symbol
                ).primaryAction()
              }
              .buttonStyle(PressScaleStyle())
              .accessibilityIdentifier("recovery.owner")
            } else if !Self.demoCodeAvailable {
              Text("Чтобы сбросить PIN-код, включите код-пароль в настройках iPhone и вернитесь сюда.")
                .font(.subheadline).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            }
            if Self.demoCodeAvailable {
              Button(action: sendCode) {
                Label("Получить SMS-код (демо)", systemImage: "message").secondaryAction()
              }
              .buttonStyle(PressScaleStyle())
              .accessibilityIdentifier("recovery.sms")
            }
          }
          .padding(.top, 8)
          Spacer()
        } else {
          PINDots(count: code.count, failed: failed)
          Button(seconds > 0 ? "Отправить ещё раз через \(seconds) с" : "Отправить код ещё раз", action: sendCode)
            .font(.footnote.weight(.medium)).disabled(seconds > 0)
          Spacer()
          PINPad(digit: enter, delete: { if !code.isEmpty { code.removeLast() } })
        }
      }
      .padding(24)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Ink.background.ignoresSafeArea())
      .overlay(alignment: .top) {
        if let sent {
          // Демо: SMS показывается баннером внутри приложения, так работает и в симуляторе.
          HStack(spacing: 10) {
            Image(systemName: "message.fill").foregroundStyle(.white)
              .frame(width: 30, height: 30).background(Tone.sea[0], in: .rect(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
              Text("Сообщения · KNFinance").font(.caption2.weight(.semibold)).foregroundStyle(Ink.secondary)
              Text("Код для сброса PIN: \(sent). Никому его не сообщайте.").font(.footnote)
            }
            Spacer(minLength: 0)
          }
          .padding(12)
          .background(.regularMaterial, in: .rect(cornerRadius: Radius.card, style: .continuous))
          .padding(.horizontal, 12).padding(.top, 6)
          .transition(.move(edge: .top).combined(with: .opacity))
          .accessibilityIdentifier("recovery.banner")
        }
      }
      .sensoryFeedback(.error, trigger: failed)
      .navigationTitle("Восстановление").navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Отмена") { dismiss() } }
      }
      .task(id: sent) {
        guard sent != nil else { return }
        seconds = 30
        while seconds > 0 {
          try? await Task.sleep(for: .seconds(1))
          seconds -= 1
        }
      }
    }
  }

  private func sendCode() {
    message = nil
    code = ""
    withAnimation(reduce ? nil : .snappy(duration: 0.3)) {
      sent = String(format: "%04d", Int.random(in: 1000...9999))
    }
  }

  private func enter(_ value: Int) {
    guard code.count < 4, let sent else { return }
    message = nil
    code.append(String(value))
    guard code.count == 4 else { return }
    if code == sent {
      verified()
    } else {
      message = "Неверный код. Проверьте SMS и попробуйте снова."
      failed += 1
      code = ""
    }
  }
}
