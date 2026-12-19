//
//  CardControls.swift
//  KNFinance
//
//  Настройки карты: онлайн-оплата, бесконтактная оплата, операции за рубежом и суточный лимит.
//

import SwiftUI

struct CardControls: View {
  let bank: Bank
  let card: CardKind
  @State private var online = true
  @State private var contactless = true
  @State private var abroad = false
  @State private var loaded = false

  static let limitOptions: [Int64?] = [nil, 50_000, 100_000, 200_000, 500_000]

  private func key(_ name: String) -> String {
    "card.\(bank.profile.rawValue).\(card.rawValue).\(name)"
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      toggle("Оплата в интернете", "globe", $online)
      Divider().padding(.leading, 56)
      toggle("Бесконтактная оплата", "wave.3.right", $contactless)
      Divider().padding(.leading, 56)
      toggle("Операции за рубежом", "airplane", $abroad)
      Divider().padding(.leading, 56)
      HStack(spacing: 12) {
        icon("gauge.with.needle")
        VStack(alignment: .leading, spacing: 2) {
          Text("Суточный лимит").font(.subheadline.weight(.medium))
          if let limit = bank.dailyLimit {
            Text("Сегодня осталось \(money(max(0, limit - bank.spentToday())))")
              .font(.caption).foregroundStyle(.secondary).monospacedDigit()
          } else {
            Text("Переводы и платежи без ограничений").font(.caption).foregroundStyle(.secondary)
          }
        }
        Spacer(minLength: 4)
        Picker("Суточный лимит", selection: Binding(
          get: { bank.dailyLimit }, set: { bank.setDailyLimit($0) })
        ) {
          ForEach(Self.limitOptions, id: \.self) { value in
            Text(value.map { money($0) } ?? "Без лимита").tag(value)
          }
        }
        .labelsHidden().pickerStyle(.menu)
        .accessibilityIdentifier("card.limit")
      }
      .padding(.horizontal, 14).padding(.vertical, 10)
      if bank.dailyLimit != nil {
        ProgressView(value: limitProgress)
          .tint(limitProgress > 0.85 ? Ink.red : .green)
          .padding(.horizontal, 14).padding(.bottom, 12)
      }
    }
    .background(Ink.surface, in: .rect(cornerRadius: 18, style: .continuous))
    .disabled(bank.isLocked(card))
    .opacity(bank.isLocked(card) ? 0.55 : 1)
    .task(id: card) { load() }
    .onChange(of: online) { save("online", online) }
    .onChange(of: contactless) { save("contactless", contactless) }
    .onChange(of: abroad) { save("abroad", abroad) }
    .sensoryFeedback(.selection, trigger: [online, contactless, abroad])
  }

  private var limitProgress: Double {
    guard let limit = bank.dailyLimit, limit > 0 else { return 0 }
    return min(1, Double(bank.spentToday()) / Double(limit))
  }

  private func load() {
    loaded = false
    let defaults = bank.defaults
    online = defaults.object(forKey: key("online")) as? Bool ?? true
    contactless = defaults.object(forKey: key("contactless")) as? Bool ?? true
    abroad = defaults.object(forKey: key("abroad")) as? Bool ?? false
    loaded = true
  }

  private func save(_ name: String, _ value: Bool) {
    guard loaded else { return }
    bank.defaults.set(value, forKey: key(name))
  }

  private func icon(_ symbol: String) -> some View {
    Image(systemName: symbol).font(.system(size: 15, weight: .semibold))
      .foregroundStyle(Ink.red)
      .frame(width: 30, height: 30)
      .background(Ink.red.opacity(0.12), in: .rect(cornerRadius: 9, style: .continuous))
  }

  private func toggle(_ title: String, _ symbol: String, _ value: Binding<Bool>) -> some View {
    Toggle(isOn: value) {
      HStack(spacing: 12) {
        icon(symbol)
        Text(title).font(.subheadline.weight(.medium))
      }
    }
    .tint(Ink.red)
    .padding(.horizontal, 14).padding(.vertical, 8)
  }
}
