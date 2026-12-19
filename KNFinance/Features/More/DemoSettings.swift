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
  init(bank: Bank) {
    self.bank = bank
    _profile = State(initialValue: bank.profile)
    _remote = State(initialValue: bank.remote)
    _address = State(initialValue: bank.address)
  }
  var body: some View {
    NavigationStack {
      Form {
        Picker("Профиль", selection: $profile) {
          ForEach(Profile.allCases, id: \.self) { Text($0.name).tag($0) }
        }
        Picker("Режим", selection: $remote) {
          Text("На устройстве").tag(false)
          Text("Демо API").tag(true)
        }
        if remote {
          TextField("Адрес API", text: $address).keyboardType(.URL).textInputAutocapitalization(
            .never
          ).autocorrectionDisabled()
          Text("На iPhone укажите адрес компьютера в общей сети Wi-Fi.").font(.footnote)
        }
        if bank.pending != nil { Text("Настройки доступны после проверки перевода.") }
        if !bank.remote {
          Section {
            if bank.showsShowcase {
              Button(role: .destructive) {
                bank.clearShowcase()
                dismiss()
              } label: {
                Label("Убрать демо-данные", systemImage: "trash")
              }
              .accessibilityIdentifier("demo.clear")
            } else {
              Button {
                bank.loadShowcase()
                dismiss()
              } label: {
                Label("Заполнить демо-данными", systemImage: "sparkles.rectangle.stack")
              }
              .accessibilityIdentifier("demo.showcase")
            }
          } header: {
            Text("Демо-данные")
          } footer: {
            Text("Три месяца операций для показа: зарплата, покупки, платежи и переводы. Текущая история на устройстве будет заменена.")
          }
        }
      }.navigationTitle("Демо-настройки")
        .toolbar {
          ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Закрыть") { dismiss() } }
          ToolbarItem(placement: .confirmationAction) {
            Button("Сохранить") {
              bank.configure(profile: profile, remote: remote, address: address)
              dismiss()
            }
            .disabled(
              bank.pending != nil || bank.sending || (remote && DemoAPI.baseURL(address) == nil))
          }
        }
    }
  }
}
