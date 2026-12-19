//
//  LockViews.swift
//  KNFinance
//
//  Created by Komron Nazarov on 19/12/26.
//

import Foundation
import SwiftUI

/// Индикатор введённых цифр: четыре тонкие черты, как гравировка на карте.
struct PINDots: View {
  let count: Int
  var failed = 0
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    HStack(spacing: 12) {
      ForEach(0..<4, id: \.self) { index in
        let filled = index < count
        Capsule()
          .fill(filled ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Color.primary.opacity(0.14)))
          .frame(width: filled ? 30 : 22, height: 4)
          .shadow(color: filled ? Ink.red.opacity(0.6) : .clear, radius: 6)
          .animation(reduce ? nil : .spring(response: 0.28, dampingFraction: 0.62), value: count)
      }
    }
    .frame(height: 12)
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

/// Кольцевая клавиатура PIN: цифры по окружности вокруг монограммы, как диск сейфа.
struct PINPad: View {
  var biometry: AppLock.Biometry? = nil
  let digit: (Int) -> Void
  let delete: () -> Void
  var biometrics: () -> Void = {}
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var appeared = false
  @State private var pressed: Int?
  @State private var tick = 0

  private let order = [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]
  private let diameter: CGFloat = 288
  private let key: CGFloat = 58

  var body: some View {
    VStack(spacing: 18) {
      ZStack {
        Circle().strokeBorder(Ink.hairline, lineWidth: 0.75)
          .frame(width: diameter - key, height: diameter - key)
        Circle().trim(from: 0, to: pressed == nil ? 0 : 1)
          .stroke(Ink.signature, style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
          .frame(width: diameter - key, height: diameter - key)
          .rotationEffect(.degrees(-90))
          .opacity(pressed == nil ? 0 : 1)
          .animation(reduce ? nil : .easeOut(duration: 0.35), value: pressed)
        Color.primary.opacity(0.85)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 64, height: 64)
          .scaleEffect(pressed == nil || reduce ? 1 : 0.94)
          .animation(reduce ? nil : .spring(duration: 0.25), value: tick)
          .accessibilityHidden(true)
        ForEach(Array(order.enumerated()), id: \.element) { index, value in
          let angle = Angle.degrees(Double(index) * 36 - 90)
          let radius = (diameter - key) / 2
          keyButton(value)
            .offset(x: cos(angle.radians) * radius, y: sin(angle.radians) * radius)
            .scaleEffect(appeared || reduce ? 1 : 0.3)
            .opacity(appeared || reduce ? 1 : 0)
            .animation(reduce ? nil : .spring(duration: 0.5, bounce: 0.35).delay(Double(index) * 0.03),
                       value: appeared)
        }
      }
      .frame(width: diameter, height: diameter)
      HStack {
        if let biometry, biometry != .none {
          Button(action: biometrics) {
            Image(systemName: biometry.symbol).font(.system(size: 24, weight: .light))
              .frame(width: 56, height: 56)
          }
          .foregroundStyle(Ink.red)
          .accessibilityLabel("Войти по \(biometry.title)")
        } else {
          Color.clear.frame(width: 56, height: 56)
        }
        Spacer()
        Button(action: delete) {
          Image(systemName: "delete.left").font(.system(size: 20, weight: .light))
            .frame(width: 56, height: 56)
        }
        .accessibilityLabel("Стереть")
      }
      .frame(width: diameter)
    }
    .buttonStyle(PressScaleStyle())
    .foregroundStyle(Color.primary)
    .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: tick)
    .onAppear { appeared = true }
  }

  private func keyButton(_ value: Int) -> some View {
    let active = pressed == value
    return Button {
      tick += 1
      pressed = value
      digit(value)
      Task {
        try? await Task.sleep(for: .milliseconds(220))
        if pressed == value { pressed = nil }
      }
    } label: {
      Text(String(value))
        .font(.system(size: 26, weight: .light, design: .rounded))
        .foregroundStyle(active ? .white : .primary)
        .frame(width: key, height: key)
        .background {
          Circle().fill(active ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Ink.surface))
            .overlay(Circle().strokeBorder(active ? Color.clear : Ink.hairline, lineWidth: 0.75))
            .shadow(color: active ? Ink.red.opacity(0.5) : .clear, radius: 10)
        }
        .animation(reduce ? nil : .easeOut(duration: 0.18), value: active)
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
    VStack(spacing: 22) {
      Spacer()
      VStack(spacing: 8) {
        Text("ДОБРО ПОЖАЛОВАТЬ").font(.caption2.weight(.semibold)).tracking(2.2)
          .foregroundStyle(.secondary)
        Text(name).font(.system(.largeTitle, design: .default, weight: .bold))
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
    .background {
      ZStack {
        Ink.background
        RadialGradient(colors: [Ink.red.opacity(0.16), .clear], center: .top,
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
