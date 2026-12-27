//
//  DemoSettings.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import SwiftUI

struct DemoSettings: View {
  let bank: Bank
  @Environment(\.dismiss) private var dismiss
  @State private var profile: Profile
  @State private var remote: Bool
  @State private var address: String
  @State private var confirming = false
  init(bank: Bank) {
    self.bank = bank
    _profile = State(initialValue: bank.profile)
    _remote = State(initialValue: bank.remote)
    _address = State(initialValue: bank.address)
  }
  private var locked: Bool { bank.pending != nil || bank.sending }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          SectionTitle("Профиль")
          Picker("Профиль", selection: $profile) {
            ForEach(Profile.allCases, id: \.self) { Text($0.name).tag($0) }
          }
          .pickerStyle(.segmented)

          SectionTitle("Режим")
          VStack(alignment: .leading, spacing: 10) {
            Picker("Режим", selection: $remote) {
              Text("На устройстве").tag(false)
              Text("Демо API").tag(true)
            }
            .pickerStyle(.segmented)
            Text(remote ? "Операции идут через демо-сервер." : "Операции хранятся только на этом iPhone.")
              .font(.footnote).foregroundStyle(Ink.secondary)
          }
          .padding(14).card(Radius.panel)
          if remote {
            TextInputCard(placeholder: "Адрес API", text: $address)
              .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
            Text("На iPhone укажите адрес компьютера в общей сети Wi-Fi.")
              .font(.footnote).foregroundStyle(Ink.secondary)
          }
          if bank.pending != nil {
            Text("Настройки доступны после проверки перевода.")
              .font(.footnote).foregroundStyle(Ink.warning)
          }
          if !bank.remote { showcase }
        }
        .padding(Space.screen)
      }
      .background(Ink.background)
      .navigationTitle("Демо-настройки")
      .navigationBarTitleDisplayMode(.inline)
        .alert("Заменить историю?", isPresented: $confirming) {
          Button("Заменить", role: .destructive) {
            if bank.showsShowcase { bank.clearShowcase() } else { bank.loadShowcase() }
            dismiss()
          }
          Button("Отмена", role: .cancel) {}
        } message: {
          Text("Все операции на этом устройстве, включая ваши, будут заменены. Отменить это нельзя.")
        }
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Закрыть") { dismiss() } }
        }
        .bottomAction("Сохранить", disabled: locked || (remote && DemoAPI.baseURL(address) == nil)) {
          bank.configure(profile: profile, remote: remote, address: address)
          dismiss()
        }
    }
  }

  @ViewBuilder private var showcase: some View {
    SectionTitle("Демо-данные")
    Button { confirming = true } label: {
      HStack(spacing: 14) {
        MarkBadge(symbol: bank.showsShowcase ? "trash" : "sparkles.rectangle.stack", size: 36)
        VStack(alignment: .leading, spacing: 1) {
          Text(bank.showsShowcase ? "Убрать демо-данные" : "Заполнить демо-данными")
            .font(.subheadline.weight(.semibold))
          Text("Зарплата, покупки и переводы за три месяца").font(.caption).foregroundStyle(Ink.secondary)
        }
        Spacer(minLength: 0)
      }
      .padding(14).card(Radius.panel).contentShape(Rectangle())
    }
    .buttonStyle(PressScaleStyle())
    .accessibilityIdentifier(bank.showsShowcase ? "demo.clear" : "demo.showcase")
    Text("Текущая история на устройстве будет заменена.")
      .font(.footnote).foregroundStyle(Ink.secondary)
  }
}
