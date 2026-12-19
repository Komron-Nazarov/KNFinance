//
//  ProfileView.swift
//  KNFinance
//
//  Профиль: визитка клиента, быстрые действия, фишки и настройки.
//

import SwiftUI

struct ProfileView: View {
  let bank: Bank
  let lock: AppLock
  @Binding var theme: AppTheme
  let openSettings: () -> Void
  let back: () -> Void
  @AppStorage("features.shakeToHide") private var shakeToHide = true

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        hero.bankEntrance()
        stats.bankEntrance(delay: 0.04)
        quickRow.bankEntrance(delay: 0.08)

        VStack(alignment: .leading, spacing: 10) {
          SectionTitle("Фишки KNFinance")
          ForecastCard(bank: bank)
          group {
            link("Копилка с округлением", "dollarsign.circle", detail: "сдача копится сама") {
              PiggyBankView(bank: bank)
            }
            .accessibilityIdentifier("profile.piggy")
            divider
            link("Разделить счёт", "person.2", detail: "доли и QR для друзей") {
              SplitBillView(bank: bank)
            }
            .accessibilityIdentifier("profile.split")
            divider
            HStack(spacing: 12) {
              GlyphBadge(symbol: "iphone.radiowaves.left.and.right", size: 32, tint: Ink.red)
              VStack(alignment: .leading, spacing: 1) {
                Text("Встряхнуть — скрыть баланс").font(.subheadline.weight(.medium))
                Text("В симуляторе: Device → Shake").font(.caption).foregroundStyle(.secondary)
              }
              Spacer(minLength: 6)
              Toggle("", isOn: $shakeToHide).labelsHidden().tint(Ink.red)
                .accessibilityLabel("Встряхнуть — скрыть баланс")
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
          }
        }
        .bankEntrance(delay: 0.12)

        VStack(alignment: .leading, spacing: 10) {
          SectionTitle("Аккаунт")
          group {
            link("Безопасность", lock.isEnabled ? "lock.shield.fill" : "lock.shield",
                 detail: lock.isEnabled ? "PIN включён" : "PIN выключен") {
              SecuritySettings(lock: lock)
            }
            .accessibilityIdentifier("profile.security")
            divider
            link("Уведомления", "bell") { AccountUpdates(bank: bank) }
            divider
            Button(action: openSettings) {
              row("Демо-настройки", "slider.horizontal.3",
                  detail: bank.remote ? "Демо API" : "На устройстве")
            }
          }
        }
        .bankEntrance(delay: 0.16)

        VStack(alignment: .leading, spacing: 10) {
          SectionTitle("Приложение")
          group {
            HStack(spacing: 12) {
              GlyphBadge(symbol: "circle.lefthalf.filled", size: 32, tint: Ink.red)
              Text("Тема").font(.subheadline.weight(.medium))
              Spacer(minLength: 4)
              Picker("Тема", selection: $theme) {
                ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
              }
              .labelsHidden().pickerStyle(.menu).accessibilityIdentifier("theme")
            }
            .padding(.horizontal, 14).frame(minHeight: 54)
            divider
            link("Параметры главной", "rectangle.3.group") { HomePreferences() }
            divider
            link("Личный журнал", "book") { JournalView() }
            divider
            link("Помощь", "questionmark.bubble") { BankHelp() }
          }
        }
        .bankEntrance(delay: 0.2)

        VStack(spacing: 6) {
          Color.primary.opacity(0.25)
            .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
            .frame(width: 28, height: 28)
          Text("KNFinance · версия 2.0").font(.caption2).foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity).padding(.top, 4)
        .accessibilityHidden(true)
      }
      .padding(20).padding(.bottom, 110)
    }
    .buttonStyle(.plain)
    .background(Ink.background)
    .navigationTitle("Профиль")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) { BankBackButton(title: "Назад", action: back) }
    }
  }

  // MARK: - Визитка

  private var hero: some View {
    HStack(spacing: 16) {
      Text(String(bank.profile.name.prefix(1)))
        .font(.system(size: 30, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .frame(width: 68, height: 68)
        .background(Ink.red.gradient, in: Circle())
        .padding(4)
        .overlay(Circle().strokeBorder(Ink.signature, lineWidth: 1.5))
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        Text(bank.profile.name).font(.title2.weight(.bold))
        Text(bank.profile.cardholder).font(.caption2.weight(.semibold)).tracking(1.4).opacity(0.6)
        HStack(spacing: 5) {
          Image(systemName: "checkmark.seal.fill").font(.caption2)
          Text("Premium · клиент с 2024").font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(.white.opacity(0.1), in: Capsule())
      }
      Spacer(minLength: 0)
    }
    .foregroundStyle(.white)
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background {
      ZStack {
        LinearGradient(colors: [Color(white: 0.14), Color(white: 0.04)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        RadialGradient(colors: [Ink.red.opacity(0.5), .clear], center: .bottomTrailing,
                       startRadius: 0, endRadius: 240)
        Color.white.opacity(0.06)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 150, height: 150)
          .offset(x: 120, y: 10)
      }
    }
    .clipShape(.rect(cornerRadius: 26, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
      .strokeBorder(LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0.02)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.7))
    .float3D(amplitude: 3.5, radius: 26)
  }

  private var stats: some View {
    let history = bank.history
    let mine = history.filter { $0.sender == bank.profile.rawValue }
    return HStack(spacing: 0) {
      stat("\(history.count)", "операций")
      Divider().frame(height: 28)
      stat(money(Insights.roundUp(mine, profile: bank.profile)), "в копилке")
      Divider().frame(height: 28)
      stat("\(bank.templates.count)", "шаблонов")
    }
    .padding(.vertical, 14)
    .card(20)
  }

  private func stat(_ value: String, _ title: String) -> some View {
    VStack(spacing: 3) {
      Text(value).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
      Text(title).font(.caption2).foregroundStyle(.secondary)
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .combine)
  }

  private var quickRow: some View {
    HStack(spacing: 10) {
      quick("Мой QR", "qrcode") { ReceiveQR(profile: bank.profile) }
      quick("Курсы", "dollarsign.arrow.circlepath") { RatesView() }
      quick("Аналитика", "chart.pie") { AnalyticsView(bank: bank) }
    }
  }

  private func quick(_ title: String, _ symbol: String,
                     @ViewBuilder destination: @escaping () -> some View) -> some View {
    NavigationLink {
      destination().bankEntrance()
    } label: {
      VStack(spacing: 8) {
        Image(systemName: symbol).font(.system(size: 18, weight: .medium)).foregroundStyle(Ink.red)
          .frame(width: 42, height: 42)
          .background(Ink.red.opacity(0.1), in: Circle())
        Text(title).font(.caption.weight(.semibold))
      }
      .frame(maxWidth: .infinity).padding(.vertical, 14)
      .card(18)
    }
    .buttonStyle(PressScaleStyle())
  }

  // MARK: - Строки

  private func group(@ViewBuilder _ content: () -> some View) -> some View {
    VStack(spacing: 0, content: content).card(20).depthScroll()
  }

  private var divider: some View { Divider().overlay(Ink.hairline).padding(.leading, 58) }

  private func link(_ title: String, _ symbol: String, detail: String? = nil,
                    @ViewBuilder destination: @escaping () -> some View) -> some View {
    NavigationLink {
      destination().bankEntrance()
    } label: {
      row(title, symbol, detail: detail)
    }
  }

  private func row(_ title: String, _ symbol: String, detail: String? = nil) -> some View {
    HStack(spacing: 12) {
      GlyphBadge(symbol: symbol, size: 32, tint: Ink.red)
      VStack(alignment: .leading, spacing: 1) {
        Text(title).font(.subheadline.weight(.medium))
        if let detail { Text(detail).font(.caption).foregroundStyle(.secondary) }
      }
      Spacer(minLength: 6)
      Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
    .contentShape(Rectangle())
  }
}
