//
//  HomeWidgets.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

import SwiftUI

private struct SavingsGoal: Codable {
  var name: String
  var target: Int64
  var saved: Int64
}

struct GoalCard: View {
  @AppStorage private var stored: Data
  @State private var editing = false
  init(profile: Profile, defaults: UserDefaults) {
    _stored = AppStorage(wrappedValue: Data(), "goal.v1." + profile.rawValue, store: defaults)
  }
  private var goal: SavingsGoal? { try? JSONDecoder().decode(SavingsGoal.self, from: stored) }
  var body: some View {
    Button {
      editing = true
    } label: {
      VStack(alignment: .leading, spacing: 9) {
        HStack {
          Label("Цель накопления", systemImage: "target").font(.subheadline)
          Spacer()
          Image(systemName: goal == nil ? "plus.circle" : "pencil")
        }.foregroundStyle(.secondary)
        if let goal {
          Text(goal.name).font(.headline)
          ProgressView(value: Double(min(goal.saved, goal.target)), total: Double(goal.target))
            .tint(Ink.red)
          Text(money(goal.saved) + " из " + money(goal.target)).font(.caption).monospacedDigit()
        } else {
          Text("Создать цель").font(.headline)
        }
      }.padding(16).background(Ink.surface, in: .rect(cornerRadius: 18)).contentShape(Rectangle())
    }.buttonStyle(.plain).accessibilityIdentifier("home.goal")
      .sheet(isPresented: $editing) {
        GoalEditor(goal: goal) { stored = try JSONEncoder().encode($0) }
      }
  }
}

private struct GoalEditor: View {
  @Environment(\.dismiss) private var dismiss
  @State private var name: String
  @State private var target: String
  @State private var saved: String
  @State private var error: String?
  let save: (SavingsGoal) throws -> Void
  init(goal: SavingsGoal?, save: @escaping (SavingsGoal) throws -> Void) {
    func input(_ amount: Int64) -> String {
      String(format: "%lld,%02lld", amount / 100, amount % 100)
    }
    _name = State(initialValue: goal?.name ?? "")
    _target = State(initialValue: goal.map { input($0.target) } ?? "")
    _saved = State(initialValue: goal.map { input($0.saved) } ?? "")
    self.save = save
  }
  var body: some View {
    NavigationStack {
      Form {
        Section("Цель") { TextField("Например, на поездку", text: $name) }
        Section("Нужно накопить, сомони") {
          TextField("Целевая сумма", text: $target).keyboardType(.decimalPad)
        }
        Section {
          TextField("Уже накоплено", text: $saved).keyboardType(.decimalPad)
        } footer: {
          Text("Ведите учёт накоплений вручную. Деньги остаются на счёте.")
        }
        if let error { Text(error).foregroundStyle(.secondary) }
      }.navigationTitle("Моя цель").toolbar {
        ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Отмена") { dismiss() } }
        ToolbarItem(placement: .confirmationAction) {
          Button("Сохранить") {
            let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let zero =
              saved.isEmpty
              || saved.range(of: #"^0+([.,]0{1,2})?$"#, options: .regularExpression) != nil
            guard !title.isEmpty, let total = LedgerEntry.parseAmount(target),
              let amount = zero ? Int64(0) : LedgerEntry.parseAmount(saved)
            else {
              error = "Укажите название и корректные суммы с точностью до двух знаков."
              return
            }
            do {
              try save(SavingsGoal(name: title, target: total, saved: amount))
              dismiss()
            } catch { self.error = "Не удалось сохранить цель." }
          }
        }
      }
    }
  }
}

struct AccountUpdates: View {
  let bank: Bank
  var body: some View {
    List {
      if let issue = bank.problem { Label(issue, systemImage: "exclamationmark.triangle") }
      if bank.pending != nil { Label("Проверяем статус перевода", systemImage: "clock") }
      ForEach(CardKind.allCases.filter { bank.isLocked($0) }, id: \.self) { card in
        Label("Карта «" + card.name + "» заблокирована", systemImage: "lock.fill")
      }
      Section("Последние движения по счёту") {
        ForEach(bank.history.prefix(5)) { OperationRow(op: $0, profile: bank.profile) }
      }
    }.navigationTitle("Уведомления")
  }
}

/// Круглые ярлыки сервисов в стиле «историй» под балансом.
struct HomeShortcuts: View {
  let bank: Bank
  let topUp: () -> Void
  let pay: (PaymentDraft) -> Void

  var body: some View {
    ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: 14) {
        Button(action: topUp) { bubble("Связь", "iphone.gen3", [Color(red: 0.55, green: 0.30, blue: 0.95), Ink.red]) }
          .accessibilityIdentifier("shortcut.mobile")
        NavigationLink {
          ProviderList(group: .utilities, open: pay).bankEntrance()
        } label: {
          bubble("ЖКХ", "house.fill", [Color(red: 0.98, green: 0.62, blue: 0.10), Ink.red])
        }
        NavigationLink {
          AnalyticsView(bank: bank)
        } label: {
          bubble("Аналитика", "chart.pie.fill", [Ink.red, Color(red: 0.95, green: 0.30, blue: 0.60)])
        }
        NavigationLink {
          RatesView()
        } label: {
          bubble("Курсы", "dollarsign.arrow.circlepath", [Color(red: 0.18, green: 0.72, blue: 0.36), Color(red: 0.10, green: 0.62, blue: 0.90)])
        }
        NavigationLink {
          ProviderList(group: .internet, open: pay).bankEntrance()
        } label: {
          bubble("Интернет", "wifi", [Color(red: 0.20, green: 0.50, blue: 0.95), Color(red: 0.36, green: 0.30, blue: 0.90)])
        }
      }
      .padding(.horizontal, 22).padding(.vertical, 2)
    }
    .scrollIndicators(.hidden)
    .padding(.horizontal, -22)
    .buttonStyle(PressScaleStyle())
  }

  private func bubble(_ title: String, _ symbol: String, _ colors: [Color]) -> some View {
    VStack(spacing: 7) {
      Image(systemName: symbol)
        .font(.system(size: 20, weight: .semibold))
        .foregroundStyle(Color.primary)
        .frame(width: 56, height: 56)
        .background(Ink.surface, in: Circle())
        .padding(3)
        .overlay {
          Circle().strokeBorder(
            AngularGradient(colors: colors + [colors[0]], center: .center), lineWidth: 2.5)
        }
      Text(title).font(.caption.weight(.medium)).lineLimit(1)
    }
    .frame(width: 70)
    .foregroundStyle(Color.primary)
  }
}
