//
//  Services.swift
//  KNFinance
//
//  Created by Komron Nazarov on 04/12/26.
//

import SwiftUI

enum ServicePage: String, CaseIterable {
  case receive = "Мой QR"
  case rates = "Курсы валют"
  case analytics = "Аналитика"
  case piggy = "Копилка"
  case split = "Разделить счёт"
  case settings = "Настройки"
  case preferences = "Параметры главной"
  case help = "Помощь"
  var icon: String {
    switch self {
    case .receive: "qrcode"
    case .rates: "dollarsign.arrow.circlepath"
    case .analytics: "chart.bar.xaxis"
    case .piggy: "dollarsign.circle.fill"
    case .split: "person.2.fill"
    case .settings: "gearshape.fill"
    case .preferences: "rectangle.3.group.fill"
    case .help: "questionmark.bubble.fill"
    }
  }
  var subtitle: String {
    switch self {
    case .receive: "Для входящих переводов"
    case .rates: "Онлайн, обновляются сами"
    case .analytics: "Траты в 3D"
    case .piggy: "Сдача копится сама"
    case .split: "Доли и QR друзьям"
    case .settings: "Тема, жесты, демо-режим"
    case .preferences: "Что показывать на главной"
    case .help: "Ответы на частые вопросы"
    }
  }
  /// Градиент значка, как у хайлайтов на главной.
  var tone: [Color] {
    switch self {
    case .receive, .settings: [Color(white: 0.55), Color(white: 0.85)]
    case .rates: [Color(red: 0, green: 0.78, blue: 0.65), Color(red: 0.12, green: 0.56, blue: 1)]
    case .analytics: [Color(red: 0.48, green: 0.38, blue: 1), Color(red: 1, green: 0.18, blue: 0.57)]
    case .piggy: [Color(red: 1, green: 0.38, blue: 0.55), Color(red: 0.98, green: 0.80, blue: 0.27)]
    case .split: [Color(red: 0.36, green: 0.42, blue: 1), Color(red: 0, green: 0.83, blue: 1)]
    case .preferences: [Color(red: 1, green: 0.18, blue: 0.33), Color(red: 1, green: 0.58, blue: 0)]
    case .help: [Color(red: 0.16, green: 0.9, blue: 0.6), Color(red: 0, green: 0.62, blue: 0.99)]
    }
  }
}

/// Значок с градиентом услуги на мягкой подложке.
struct ToneBadge: View {
  let symbol: String
  let tone: [Color]
  var size: CGFloat = 40

  var body: some View {
    let gradient = LinearGradient(colors: tone, startPoint: .bottomLeading, endPoint: .topTrailing)
    Image(systemName: symbol)
      .font(.system(size: size * 0.42, weight: .semibold))
      .foregroundStyle(.white)
      .frame(width: size, height: size)
      .background {
        RoundedRectangle(cornerRadius: size * 0.32, style: .continuous).fill(gradient)
          .overlay(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
            .fill(LinearGradient(colors: [.white.opacity(0.35), .clear], startPoint: .top, endPoint: .center)))
          .shadow(color: (tone.last ?? .clear).opacity(0.35), radius: 6, y: 3)
      }
      .accessibilityHidden(true)
  }
}

struct Services: View {
  let bank: Bank
  @Binding var path: [ServicePage]
  @Binding var theme: AppTheme
  let scan, configure: () -> Void

  var body: some View {
    NavigationStack(path: $path) {
      ScrollView {
        VStack(alignment: .leading, spacing: 22) {
          HStack(spacing: 12) {
            NavigationLink(value: ServicePage.receive) {
              heroTile("Мой QR", "Получить перевод", "qrcode", dark: true)
            }
            .accessibilityLabel("Мой QR")
            Button(action: scan) {
              heroTile("Сканер", "Оплатить по QR", "viewfinder", dark: false)
            }
            .accessibilityLabel("Сканер QR")
          }
          .buttonStyle(Depth3DStyle())
          .bankEntrance()

          SectionTitle("Финансы")
          LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                    spacing: 12) {
            ForEach([ServicePage.analytics, .rates, .piggy, .split], id: \.self) { page in
              NavigationLink(value: page) { gridTile(page) }
                .accessibilityLabel(page.rawValue)
                .depthScroll()
            }
          }
          .buttonStyle(Depth3DStyle(tilt: 10))
          .bankEntrance(delay: 0.05)

          SectionTitle("Приложение")
          VStack(spacing: 0) {
            ForEach([ServicePage.settings, .preferences, .help], id: \.self) { page in
              NavigationLink(value: page) { serviceRow(page) }
                .accessibilityLabel(page.rawValue)
              if page != .help { Divider().overlay(Ink.hairline).padding(.leading, 66) }
            }
          }
          .card(22)
          .bankEntrance(delay: 0.1)

          support.bankEntrance(delay: 0.14)
        }
        .padding(20).padding(.bottom, 90)
      }
      .background(Ink.background).buttonStyle(.plain).navigationTitle("Ещё")
      .navigationDestination(for: ServicePage.self) { page in
        switch page {
        case .receive: ReceiveQR(profile: bank.profile).bankEntrance()
        case .rates: RatesView()
        case .analytics: AnalyticsView(bank: bank)
        case .piggy: PiggyBankView(bank: bank)
        case .split: SplitBillView(bank: bank)
        case .preferences: HomePreferences().bankEntrance()
        case .settings: AppSettings(theme: $theme, configure: configure).bankEntrance()
        case .help: BankHelp().bankEntrance()
        }
      }
    }
  }

  private func heroTile(_ title: String, _ subtitle: String, _ symbol: String, dark: Bool) -> some View {
    VStack(alignment: .leading, spacing: 18) {
      Image(systemName: symbol).font(.system(size: 26, weight: .medium))
        .frame(width: 50, height: 50)
        .background(dark ? Color.white : Color.white.opacity(0.18),
                    in: .rect(cornerRadius: 15, style: .continuous))
        .foregroundStyle(dark ? Color.black : Color.white)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).font(.headline)
        Text(subtitle).font(.caption).opacity(0.7)
      }
    }
    .foregroundStyle(.white)
    .padding(16)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background {
      ZStack {
        if dark {
          LinearGradient(colors: [Color(white: 0.16), Color(white: 0.05)],
                         startPoint: .topLeading, endPoint: .bottomTrailing)
          RadialGradient(colors: [Ink.red.opacity(0.4), .clear], center: .topTrailing,
                         startRadius: 0, endRadius: 180)
        } else {
          LinearGradient(colors: [Color(red: 0.95, green: 0.08, blue: 0.22), Color(red: 0.55, green: 0, blue: 0.1)],
                         startPoint: .topLeading, endPoint: .bottomTrailing)
        }
      }
    }
    .clipShape(.rect(cornerRadius: 24, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
      .strokeBorder(.white.opacity(0.14), lineWidth: 0.6))
    .shadow(color: (dark ? Color.black : Ink.red).opacity(0.25), radius: 14, y: 8)
    .float3D(amplitude: dark ? 4 : -4, radius: 24)
  }

  private func gridTile(_ page: ServicePage) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      ToneBadge(symbol: page.icon, tone: page.tone, size: 40)
      VStack(alignment: .leading, spacing: 2) {
        Text(page.rawValue).font(.subheadline.weight(.semibold)).lineLimit(1)
        Text(page.subtitle).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
      }
    }
    .padding(14)
    .frame(maxWidth: .infinity, alignment: .leading)
    .card(20)
  }

  private func serviceRow(_ page: ServicePage) -> some View {
    HStack(spacing: 14) {
      ToneBadge(symbol: page.icon, tone: page.tone, size: 36)
      VStack(alignment: .leading, spacing: 1) {
        Text(page.rawValue).font(.subheadline.weight(.semibold))
        Text(page.subtitle).font(.caption).foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
    }
    .padding(.horizontal, 14).padding(.vertical, 11).contentShape(Rectangle())
  }

  private var support: some View {
    HStack(spacing: 14) {
      ZStack(alignment: .bottomTrailing) {
        Color.primary.opacity(0.85)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 30, height: 30)
          .frame(width: 48, height: 48)
          .background(Ink.raised, in: Circle())
        Circle().fill(Ink.positive).frame(width: 11, height: 11)
          .overlay(Circle().strokeBorder(Ink.surface, lineWidth: 2))
      }
      VStack(alignment: .leading, spacing: 2) {
        Text("Поддержка 24/7").font(.subheadline.weight(.semibold))
        Text("Отвечаем в среднем за 1 минуту").font(.caption).foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "bubble.left.and.text.bubble.right.fill")
        .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
        .frame(width: 38, height: 38).background(Ink.red.gradient, in: Circle())
    }
    .padding(14)
    .card(22)
    .accessibilityElement(children: .combine)
  }
}

/// Настройки приложения: тема с живым превью, жесты и демо-режим.
struct AppSettings: View {
  @Binding var theme: AppTheme
  let configure: () -> Void
  @AppStorage("features.shakeToHide") private var shakeToHide = true
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        SectionTitle("Оформление")
        HStack(spacing: 10) {
          ForEach(AppTheme.allCases, id: \.self) { option in
            Button {
              withAnimation(reduce ? nil : .snappy(duration: 0.25)) { theme = option }
            } label: {
              themeTile(option)
            }
            .buttonStyle(Depth3DStyle(tilt: 10))
            .accessibilityLabel(option.title)
            .accessibilityAddTraits(theme == option ? .isSelected : [])
          }
        }
        .sensoryFeedback(.selection, trigger: theme)

        SectionTitle("Жесты")
        HStack(spacing: 14) {
          ToneBadge(symbol: "iphone.radiowaves.left.and.right",
                    tone: [Color(red: 1, green: 0.18, blue: 0.33), Color(red: 1, green: 0.58, blue: 0)], size: 36)
          VStack(alignment: .leading, spacing: 1) {
            Text("Встряхнуть — скрыть баланс").font(.subheadline.weight(.semibold))
            Text("В симуляторе: Device → Shake").font(.caption).foregroundStyle(.secondary)
          }
          Spacer(minLength: 6)
          Toggle("", isOn: $shakeToHide).labelsHidden().tint(Ink.red)
        }
        .padding(14).card(20)

        SectionTitle("Демо")
        Button(action: configure) {
          HStack(spacing: 14) {
            ToneBadge(symbol: "network", tone: [Color(red: 0.36, green: 0.42, blue: 1), Color(red: 0, green: 0.83, blue: 1)], size: 36)
            VStack(alignment: .leading, spacing: 1) {
              Text("Демопрофиль и API").font(.subheadline.weight(.semibold))
              Text("Профиль, сервер и сброс данных").font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
          }
          .padding(14).card(20).contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
      }
      .padding(20).padding(.bottom, 90)
    }
    .background(Ink.background)
    .navigationTitle(ServicePage.settings.rawValue)
  }

  private func themeTile(_ option: AppTheme) -> some View {
    let chosen = theme == option
    return VStack(spacing: 10) {
      ZStack {
        switch option {
        case .light: Color(white: 0.96)
        case .dark: Color(white: 0.08)
        case .system:
          HStack(spacing: 0) { Color(white: 0.96); Color(white: 0.08) }
        }
        VStack(alignment: .leading, spacing: 5) {
          RoundedRectangle(cornerRadius: 3).fill(Ink.red).frame(width: 26, height: 6)
          RoundedRectangle(cornerRadius: 3).fill(Color.gray.opacity(0.5)).frame(width: 40, height: 5)
          RoundedRectangle(cornerRadius: 3).fill(Color.gray.opacity(0.35)).frame(width: 32, height: 5)
        }
      }
      .frame(height: 74)
      .clipShape(.rect(cornerRadius: 14, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
        .strokeBorder(chosen ? Ink.red : Ink.hairline, lineWidth: chosen ? 2 : 0.75))
      Text(option.title).font(.caption.weight(chosen ? .semibold : .regular))
        .foregroundStyle(chosen ? Color.primary : Color.secondary)
    }
    .frame(maxWidth: .infinity)
  }
}

struct HomePreferences: View {
  @AppStorage("home.recentCount") private var recentCount = 3
  @AppStorage("home.showShortcuts") private var showShortcuts = true
  @AppStorage("home.showSpending") private var showSpending = true
  @AppStorage("home.showGoal") private var showGoal = true

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        SectionTitle("Последние операции")
        VStack(alignment: .leading, spacing: 10) {
          Text("Сколько показывать на главной").font(.subheadline).foregroundStyle(.secondary)
          Picker("Количество на главной", selection: $recentCount) {
            ForEach([1, 3, 5], id: \.self) { Text(String($0)).tag($0) }
          }
          .pickerStyle(.segmented)
        }
        .padding(14).card(20)

        SectionTitle("Блоки главной")
        VStack(spacing: 0) {
          toggle("Хайлайты услуг", "circle.hexagongrid.fill",
                 [Color(red: 1, green: 0.18, blue: 0.33), Color(red: 1, green: 0.58, blue: 0)], $showShortcuts)
          Divider().overlay(Ink.hairline).padding(.leading, 64)
          toggle("Траты за месяц", "chart.bar.xaxis",
                 [Color(red: 0.48, green: 0.38, blue: 1), Color(red: 1, green: 0.18, blue: 0.57)], $showSpending)
          Divider().overlay(Ink.hairline).padding(.leading, 64)
          toggle("Цель накоплений", "target",
                 [Color(red: 0, green: 0.78, blue: 0.65), Color(red: 0.12, green: 0.56, blue: 1)], $showGoal)
        }
        .card(20)
        Text("Изменения сразу видны на главной.").font(.footnote).foregroundStyle(.secondary)
      }
      .padding(20).padding(.bottom, 90)
    }
    .background(Ink.background)
    .navigationTitle(ServicePage.preferences.rawValue)
  }

  private func toggle(_ title: String, _ symbol: String, _ tone: [Color], _ value: Binding<Bool>) -> some View {
    HStack(spacing: 14) {
      ToneBadge(symbol: symbol, tone: tone, size: 36)
      Text(title).font(.subheadline.weight(.semibold))
      Spacer()
      Toggle("", isOn: value).labelsHidden().tint(Ink.red).accessibilityLabel(title)
    }
    .padding(.horizontal, 14).padding(.vertical, 10)
  }
}

struct BankHelp: View {
  @State private var open: Int? = 0
  @Environment(\.accessibilityReduceMotion) private var reduce

  private let items: [(String, String, String)] = [
    ("qrcode", "Как получить перевод по QR?",
     "Откройте «Ещё → Мой QR». Укажите сумму по желанию и покажите код отправителю или поделитесь изображением."),
    ("phone.fill", "Как перевести по номеру телефона?",
     "В «Перевести» выберите «По номеру», введите номер или нажмите значок контакта и выберите человека из адресной книги."),
    ("arrow.left.arrow.right", "Как перевести между телефонами?",
     "Выберите один демосервер и разные профили на устройствах. Отправитель сканирует код и подтверждает перевод."),
    ("camera.fill", "Что делать без камеры?",
     "В сканере выберите изображение из фото или нажмите «Считать демо-код», чтобы пройти сценарий с суммой 120 с."),
    ("lock.shield.fill", "Как защитить вход?",
     "Профиль → Безопасность → включите PIN-код и Face ID. Приложение блокируется при уходе в фон."),
    ("iphone.radiowaves.left.and.right", "Как быстро скрыть баланс?",
     "Встряхните телефон. В симуляторе: меню Device → Shake или ⌃⌘Z."),
  ]

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 10) {
        ForEach(Array(items.enumerated()), id: \.offset) { index, item in
          let expanded = open == index
          VStack(alignment: .leading, spacing: 10) {
            Button {
              withAnimation(reduce ? nil : .snappy(duration: 0.28)) { open = expanded ? nil : index }
            } label: {
              HStack(spacing: 12) {
                GlyphBadge(symbol: item.0, size: 34, tint: Ink.red)
                Text(item.1).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                Spacer(minLength: 6)
                Image(systemName: "chevron.down").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                  .rotationEffect(.degrees(expanded ? 180 : 0))
              }
              .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if expanded {
              Text(item.2).font(.subheadline).foregroundStyle(.secondary)
                .padding(.leading, 46)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
          }
          .padding(14)
          .card(20)
        }
      }
      .padding(20).padding(.bottom, 90)
    }
    .background(Ink.background)
    .navigationTitle(ServicePage.help.rawValue)
  }
}
