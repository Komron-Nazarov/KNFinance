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
  case settings = "Настройки"
  case preferences = "Параметры главной"
  case help = "Помощь"
  var icon: String {
    switch self {
    case .receive: "qrcode"
    case .rates: "dollarsign.arrow.circlepath"
    case .analytics: "chart.pie"
    case .settings: "gearshape"
    case .preferences: "slider.horizontal.3"
    case .help: "questionmark.circle"
    }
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
        VStack(alignment: .leading, spacing: 20) {
          NavigationLink(value: ServicePage.receive) {
            HStack(spacing: 18) {
              Image(systemName: "qrcode").font(.system(size: 38, weight: .regular))
                .padding(12).background(.white, in: .rect(cornerRadius: 16, style: .continuous))
                .foregroundStyle(.black)
              VStack(alignment: .leading, spacing: 4) {
                Text("Мой QR").font(.title2.bold())
                Text("Для входящих переводов").font(.subheadline).opacity(0.6)
              }
              Spacer()
              Image(systemName: "arrow.up.right").font(.system(size: 14, weight: .bold))
                .frame(width: 32, height: 32).background(Ink.red.gradient, in: Circle())
            }.padding(20).foregroundStyle(.white)
              .background {
                ZStack {
                  LinearGradient(colors: [Color(white: 0.14), Color(white: 0.04)],
                                 startPoint: .topLeading, endPoint: .bottomTrailing)
                  RadialGradient(colors: [Ink.red.opacity(0.45), .clear], center: .topTrailing,
                                 startRadius: 0, endRadius: 240)
                }
              }
              .clipShape(.rect(cornerRadius: 26, style: .continuous))
              .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(.white.opacity(0.10), lineWidth: 0.5))
          }.accessibilityLabel("Мой QR").bankEntrance()
          Button(action: scan) {
            serviceRow("QR-сканер", icon: "viewfinder")
          }.card(20).bankEntrance(delay: 0.06)
          SectionTitle("Финансы")
          VStack(spacing: 0) {
            ForEach([ServicePage.analytics, .rates], id: \.self) { page in
              NavigationLink(value: page) { serviceRow(page.rawValue, icon: page.icon) }
              if page != .rates { Divider().padding(.leading, 64) }
            }
          }.card(20).bankEntrance(delay: 0.09)
          SectionTitle("Приложение")
          VStack(spacing: 0) {
            ForEach([ServicePage.settings, .preferences, .help], id: \.self) { page in
              NavigationLink(value: page) { serviceRow(page.rawValue, icon: page.icon) }
              if page != .help { Divider().padding(.leading, 64) }
            }
          }.card(20).bankEntrance(delay: 0.12)
        }.padding(20)
      }.background(Ink.background).buttonStyle(.plain).navigationTitle("Ещё")
        .navigationDestination(for: ServicePage.self) { page in
          switch page {
          case .receive: ReceiveQR(profile: bank.profile).bankEntrance()
          case .rates: RatesView()
          case .analytics: AnalyticsView(bank: bank)
          case .preferences:
            HomePreferences().bankEntrance()
          case .settings:
            Form {
              Picker("Тема", selection: $theme) {
                ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
              }
              Button(action: configure) { Label("Демопрофиль и API", systemImage: "network") }
              link(.preferences)
            }.bankEntrance().navigationTitle(page.rawValue)
          case .help:
            BankHelp().bankEntrance()
          }
        }
    }
  }
  private func serviceRow(_ name: String, icon: String) -> some View {
    HStack(spacing: 12) {
      GlyphBadge(symbol: icon, size: 36)
      Text(name).font(.subheadline.weight(.semibold))
      Spacer()
      Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
    }.padding(.horizontal, 14).padding(.vertical, 11).contentShape(Rectangle())
  }
  private func link(_ page: ServicePage) -> some View {
    NavigationLink(value: page) { Label(page.rawValue, systemImage: page.icon) }
  }
}

struct HomePreferences: View {
  @AppStorage("home.recentCount") private var recentCount = 3

  var body: some View {
    Form {
      Section("Последние операции") {
        Picker("Количество на главной", selection: $recentCount) {
          ForEach([1, 3, 5], id: \.self) { Text(String($0)).tag($0) }
        }.pickerStyle(.segmented)
      }
    }.navigationTitle(ServicePage.preferences.rawValue)
  }
}

struct BankHelp: View {
  var body: some View {
    List {
      DisclosureGroup("Как получить перевод по QR?") {
        Text(
          "Откройте «Ещё → Мой QR». Укажите сумму по желанию и покажите код отправителю или поделитесь изображением."
        )
      }
      DisclosureGroup("Как перевести между телефонами?") {
        Text(
          "Выберите один демосервер и разные профили на устройствах. Отправитель сканирует код и подтверждает перевод. Квитанция появится в истории."
        )
      }
      DisclosureGroup("Что делать без камеры?") {
        Text(
          "В сканере выберите изображение из фото или нажмите «Считать демо-код», чтобы пройти сценарий с суммой 120 с."
        )
      }
    }.navigationTitle(ServicePage.help.rawValue)
  }
}
