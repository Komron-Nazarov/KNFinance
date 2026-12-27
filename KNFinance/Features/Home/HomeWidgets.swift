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
  @Environment(\.hidesAmounts) private var hidesAmounts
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
          Image(systemName: goal == nil ? "plus.circle" : "pencil").accessibilityHidden(true)
        }.foregroundStyle(Ink.secondary)
        if let goal {
          Text(goal.name).font(.headline)
          ProgressView(value: Double(min(goal.saved, goal.target)), total: Double(goal.target))
            .tint(Ink.positive)
          Text(money(goal.saved, hidden: hidesAmounts) + " из " + money(goal.target, hidden: hidesAmounts)).font(.caption).monospacedDigit()
        } else {
          Text("Создать цель").font(.headline)
        }
      }.padding(16).card(Radius.card).contentShape(Rectangle())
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
  /// Доля накопленного для живого превью, пока вводятся суммы.
  private var progress: Double {
    guard let total = LedgerEntry.parseAmount(target), let amount = LedgerEntry.parseAmount(saved)
    else { return 0 }
    return min(1, Double(amount) / Double(total))
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
              MarkBadge(symbol: "target", size: 44)
              Text(name.isEmpty ? "Новая цель" : name).font(.title3.weight(.bold)).lineLimit(2)
              Spacer(minLength: 8)
              Text("\(Int(progress * 100))%").font(.headline).monospacedDigit()
            }
            ProgressView(value: progress).tint(Ink.positive)
          }
          .heroCard()
          .accessibilityElement(children: .combine)

          SectionTitle("Название")
          TextInputCard(placeholder: "Например, на поездку", text: $name)
          SectionTitle("Нужно накопить")
          AmountField(text: $target, label: "Целевая сумма", identifier: "goal.target")
          SectionTitle("Уже накоплено")
          AmountField(text: $saved, label: "Уже накоплено", identifier: "goal.saved")
          Text("Ведите учёт накоплений вручную. Деньги остаются на счёте.")
            .font(.footnote).foregroundStyle(Ink.secondary)
          if let error { Text(error).font(.footnote).foregroundStyle(Ink.warning) }
        }
        .padding(Space.screen)
      }
      .scrollDismissesKeyboard(.interactively)
      .background(Ink.background)
      .navigationTitle("Моя цель")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Отмена") { dismiss() } }
      }
      .bottomAction("Сохранить", action: submit)
    }
  }

  private func submit() {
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
    }.bankForm().navigationTitle("Уведомления")
  }
}

/// Круглые ярлыки сервисов в стиле «историй» под балансом.
struct HomeShortcuts: View {
  let bank: Bank
  let topUp: () -> Void
  let pay: (PaymentDraft) -> Void
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var appeared = false

  var body: some View {
    ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: 14) {
        Button(action: topUp) { bubble("Связь", "iphone.gen3", 0) }
          .accessibilityIdentifier("shortcut.mobile")
        NavigationLink {
          ProviderList(group: .utilities, open: pay).bankEntrance().pushedScreen()
        } label: {
          bubble("ЖКХ", "house.fill", 1)
        }
        NavigationLink {
          AnalyticsView(bank: bank).pushedScreen()
        } label: {
          bubble("Аналитика", "chart.bar.xaxis", 2)
        }
        NavigationLink {
          RatesView().pushedScreen()
        } label: {
          bubble("Курсы", "dollarsign.arrow.circlepath", 3)
        }
        NavigationLink {
          PiggyBankView(bank: bank).pushedScreen()
        } label: {
          bubble("Копилка", "dollarsign.circle.fill", 4)
        }
        NavigationLink {
          SplitBillView(bank: bank).pushedScreen()
        } label: {
          bubble("Разделить", "person.2.fill", 5)
        }
        NavigationLink {
          ProviderList(group: .internet, open: pay).bankEntrance().pushedScreen()
        } label: {
          bubble("Интернет", "wifi", 6)
        }
      }
      .padding(.horizontal, Space.screen).padding(.vertical, 6)
    }
    .scrollIndicators(.hidden)
    .padding(.horizontal, -Space.screen)
    .buttonStyle(Depth3DStyle(tilt: 18))
    .onAppear { appeared = true }
  }

  private func bubble(_ title: String, _ symbol: String, _ index: Int) -> some View {
    let gradient = LinearGradient(colors: [Ink.red, Ink.platinum.opacity(0.6)],
                                  startPoint: .topTrailing, endPoint: .bottomLeading)
    return VStack(spacing: 7) {
      MarkBadge(symbol: symbol, size: 56, round: true)
        .padding(3)
        .overlay {
          Circle().trim(from: 0, to: appeared || reduce ? 1 : 0)
            .stroke(gradient, style: StrokeStyle(lineWidth: 1.8, lineCap: .round))
            .rotationEffect(.degrees(-90))
            .animation(reduce ? nil : .easeOut(duration: 0.5).delay(0.1 + Double(index) * 0.04),
                       value: appeared)
        }
        .rotation3DEffect(.degrees(appeared || reduce ? 0 : -70), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
        .opacity(appeared || reduce ? 1 : 0)
        .animation(reduce ? nil : .spring(duration: 0.45, bounce: 0.3).delay(Double(index) * 0.035),
                   value: appeared)
      Text(title).font(.caption.weight(.medium)).lineLimit(1)
    }
    .frame(width: 70)
    .foregroundStyle(Color.primary)
  }

}
