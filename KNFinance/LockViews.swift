//
//  LockViews.swift
//  KNFinance
//
//  Created by Komron Nazarov on 19/12/26.
//

import Foundation
import SwiftUI

/// Индикатор введённых цифр PIN-кода.
struct PINDots: View {
  let count: Int
  var failed = 0
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    HStack(spacing: 18) {
      ForEach(0..<4, id: \.self) { index in
        Circle()
          .fill(index < count ? Ink.red : Color.primary.opacity(0.14))
          .frame(width: 13, height: 13)
          .scaleEffect(index < count && !reduce ? 1.12 : 1)
          .animation(reduce ? nil : .spring(response: 0.22, dampingFraction: 0.6), value: count)
      }
    }
    .keyframeAnimator(initialValue: 0.0, trigger: failed) { [reduce] content, offset in
      content.offset(x: reduce ? 0 : offset)
    } keyframes: { _ in
      KeyframeTrack {
        LinearKeyframe(-10, duration: 0.06)
        LinearKeyframe(9, duration: 0.07)
        LinearKeyframe(-6, duration: 0.07)
        LinearKeyframe(0, duration: 0.08)
      }
    }
    .accessibilityElement()
    .accessibilityLabel("Введено цифр: \(count) из 4")
  }
}

/// Цифровая клавиатура для PIN-кода.
struct PINPad: View {
  var biometry: AppLock.Biometry? = nil
  let digit: (Int) -> Void
  let delete: () -> Void
  var biometrics: () -> Void = {}

  var body: some View {
    Grid(horizontalSpacing: 26, verticalSpacing: 16) {
      ForEach([[1, 2, 3], [4, 5, 6], [7, 8, 9]], id: \.self) { row in
        GridRow { ForEach(row, id: \.self) { key($0) } }
      }
      GridRow {
        if let biometry, biometry != .none {
          Button(action: biometrics) {
            Image(systemName: biometry.symbol).font(.system(size: 26)).frame(width: 74, height: 74)
          }
          .foregroundStyle(Ink.red)
          .accessibilityLabel("Войти по \(biometry.title)")
        } else {
          Color.clear.frame(width: 74, height: 74)
        }
        key(0)
        Button(action: delete) {
          Image(systemName: "delete.left").font(.system(size: 22)).frame(width: 74, height: 74)
        }
        .accessibilityLabel("Стереть")
      }
    }
    .buttonStyle(PressScaleStyle())
    .foregroundStyle(Color.primary)
  }

  private func key(_ value: Int) -> some View {
    Button {
      digit(value)
    } label: {
      Text(String(value))
        .font(.system(size: 30, weight: .medium, design: .rounded))
        .frame(width: 74, height: 74)
        .background(Ink.surface, in: Circle())
    }
    .accessibilityLabel(String(value))
    .accessibilityIdentifier("pin.\(value)")
  }
}

/// Экран блокировки приложения.
struct LockScreen: View {
  let lock: AppLock
  let name: String
  /// Face ID запрашивается только когда экран действительно виден (после заставки).
  var ready = true
  @State private var pin = ""
  @State private var message: String?
  @State private var failed = 0
  @State private var success = 0

  var body: some View {
    VStack(spacing: 26) {
      Spacer()
      Color.white.opacity(1)
        .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
        .frame(width: 72, height: 72)
        .colorMultiply(Ink.red)
        .accessibilityHidden(true)
      VStack(spacing: 8) {
        Text("Здравствуйте, \(name)").font(.title2.weight(.bold))
        Text(message ?? "Введите PIN-код")
          .font(.subheadline)
          .foregroundStyle(message == nil ? Color.secondary : Ink.red)
          .multilineTextAlignment(.center)
          .contentTransition(.opacity)
      }
      PINDots(count: pin.count, failed: failed)
      Spacer()
      PINPad(
        biometry: lock.canUseBiometrics ? lock.biometry : nil,
        digit: enter, delete: { if !pin.isEmpty { pin.removeLast() } },
        biometrics: { Task { await lock.unlockWithBiometrics() } })
      Spacer(minLength: 12)
    }
    .padding(24)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Ink.background.ignoresSafeArea())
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
    switch lock.verify(pin) {
    case .unlocked:
      success += 1
    case .wrong(let left):
      message = "Неверный PIN-код. Осталось попыток: \(left)"
      failed += 1
    case .blocked(let until):
      message = "Слишком много попыток. Повторите после "
        + until.formatted(date: .omitted, time: .shortened)
      failed += 1
    }
    pin = ""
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
            .font(.system(size: 44)).foregroundStyle(Ink.red)
            .symbolEffect(.bounce, value: failed)
        }
        Text(first == nil ? (onboarding ? "Защитите вход" : "Придумайте PIN-код") : "Повторите PIN-код")
          .font(.title2.weight(.bold))
        Text(message ?? (onboarding && first == nil
          ? "Придумайте 4 цифры. Они понадобятся при каждом входе в KNFinance."
          : "4 цифры для входа в приложение"))
          .font(.subheadline).foregroundStyle(message == nil ? Color.secondary : Ink.red)
          .multilineTextAlignment(.center)
        PINDots(count: pin.count, failed: failed)
        if lock.biometry != .none {
          Toggle("Входить по \(lock.biometry.title)", isOn: $biometrics)
            .tint(Ink.red).padding(.horizontal, 24)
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
    lock.enable(pin: pin, biometrics: biometrics && lock.biometry != .none)
    dismiss()
  }
}

/// Раздел «Безопасность» в профиле.
struct SecuritySettings: View {
  let lock: AppLock
  @State private var settingUp = false

  var body: some View {
    @Bindable var lock = lock
    Form {
      Section {
        Toggle(
          "Вход по PIN-коду",
          isOn: Binding(get: { lock.isEnabled }, set: { $0 ? (settingUp = true) : lock.disable() })
        )
        .tint(Ink.red)
        .accessibilityIdentifier("security.pin")
        if lock.isEnabled {
          if lock.biometry != .none {
            Toggle("Вход по \(lock.biometry.title)", isOn: $lock.biometricsEnabled).tint(Ink.red)
          }
          Picker("Автоблокировка", selection: $lock.autoLockAfter) {
            ForEach(AppLock.autoLockOptions, id: \.self) { seconds in
              Text(seconds == 0 ? "Сразу" : seconds < 60 ? "Через \(seconds) с" : "Через \(seconds / 60) мин")
                .tag(seconds)
            }
          }
          Button("Сменить PIN-код") { settingUp = true }
        }
      } footer: {
        Text("PIN-код хранится в Keychain в виде солёного хеша и не покидает устройство. После пяти неверных попыток ввод блокируется на минуту.")
      }
      Section {
        Label("Приложение скрывает данные в переключателе приложений.", systemImage: "eye.slash")
        Label("Реквизиты карты открываются после подтверждения владельца.", systemImage: "creditcard")
      }
      .font(.subheadline).foregroundStyle(.secondary)
    }
    .scrollContentBackground(.hidden).background(Ink.background)
    .navigationTitle("Безопасность")
    .sheet(isPresented: $settingUp) { PINSetup(lock: lock) }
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
