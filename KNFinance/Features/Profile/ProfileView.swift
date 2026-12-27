//
//  ProfileView.swift
//  KNFinance
//
//  Профиль: визитка клиента, безопасность и настройки. Сервисы собраны на главной и в «Ещё».
//

import SwiftUI

struct ProfileView: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let bank: Bank
  let lock: AppLock
  @Binding var theme: AppTheme
  let openSettings: () -> Void
  let erase: () -> Void
  let back: () -> Void

  private static let version =
    Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        hero.bankEntrance()
        stats.bankEntrance(delay: 0.04)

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
        .bankEntrance(delay: 0.08)

        VStack(alignment: .leading, spacing: 10) {
          SectionTitle("Приложение")
          group {
            link("Оформление и жесты", "circle.lefthalf.filled", detail: "Тема: " + theme.title.lowercased()) {
              AppSettings(theme: $theme)
            }
            .accessibilityIdentifier("profile.appearance")
            divider
            link("Параметры главной", "rectangle.3.group", detail: "что показывать на первом экране") {
              HomePreferences()
            }
            divider
            link("Документы и данные", "doc.text", detail: "конфиденциальность, соглашение, удаление") {
              LegalView(bank: bank, authorize: { await lock.confirm(reason: $0) }, erase: erase)
            }
            .accessibilityIdentifier("profile.legal")
          }
        }
        .bankEntrance(delay: 0.12)

        VStack(spacing: 6) {
          Color.primary.opacity(0.25)
            .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
            .frame(width: 28, height: 28)
          Text("KNFinance · версия " + Self.version).font(.caption2).foregroundStyle(Ink.secondary)
        }
        .frame(maxWidth: .infinity).padding(.top, 4)
        .accessibilityHidden(true)
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .buttonStyle(.plain)
    .background(Ink.background)
    .navigationTitle("Профиль")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) { BankBackButton(title: "Назад", closes: false, action: back) }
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
          Text("Premium").font(.caption2.weight(.semibold))
        }
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(Ink.heroText.opacity(0.08), in: Capsule())
      }
      Spacer(minLength: 0)
    }
    .foregroundStyle(Ink.heroText)
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background {
      ZStack {
        LinearGradient(colors: [Ink.heroTop, Ink.heroBottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        RadialGradient(colors: [Ink.heroGlow.opacity(0.5), .clear], center: .bottomTrailing,
                       startRadius: 0, endRadius: 240)
        Ink.heroLine
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 150, height: 150)
          .offset(x: 120, y: 10)
      }
    }
    .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: Radius.hero, style: .continuous)
      .strokeBorder(LinearGradient(colors: [Ink.heroText.opacity(0.16), Ink.heroText.opacity(0.03)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.7))
    .float3D(radius: 26)
  }

  private var stats: some View {
    let history = bank.history
    let mine = history.filter { $0.sender == bank.profile.rawValue }
    return HStack(spacing: 0) {
      stat("\(history.count)", "операций")
      Divider().frame(height: 28)
      stat(money(Insights.roundUp(mine, profile: bank.profile), hidden: hidesAmounts), "в копилке")
      Divider().frame(height: 28)
      stat("\(bank.templates.count)", "шаблонов")
    }
    .padding(.vertical, 14)
    .card(Radius.panel)
  }

  private func stat(_ value: String, _ title: String) -> some View {
    VStack(spacing: 3) {
      Text(value).font(.headline).monospacedDigit().lineLimit(1).minimumScaleFactor(0.7)
      Text(title).font(.caption2).foregroundStyle(Ink.secondary)
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .combine)
  }

  // MARK: - Строки

  private func group(@ViewBuilder _ content: () -> some View) -> some View {
    VStack(spacing: 0, content: content).card(Radius.panel).depthScroll()
  }

  private var divider: some View { Divider().overlay(Ink.hairline).padding(.leading, 58) }

  private func link(_ title: String, _ symbol: String, detail: String? = nil,
                    @ViewBuilder destination: @escaping () -> some View) -> some View {
    NavigationLink {
      destination().bankEntrance().pushedScreen()
    } label: {
      row(title, symbol, detail: detail)
    }
  }

  private func row(_ title: String, _ symbol: String, detail: String? = nil) -> some View {
    HStack(spacing: 12) {
      MarkBadge(symbol: symbol, size: 32)
      VStack(alignment: .leading, spacing: 1) {
        Text(title).font(.subheadline.weight(.medium))
        if let detail { Text(detail).font(.caption).foregroundStyle(Ink.secondary) }
      }
      Spacer(minLength: 6)
      Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary).accessibilityHidden(true)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
    .contentShape(Rectangle())
  }
}
