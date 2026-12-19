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
      }.padding(16).card(18).contentShape(Rectangle())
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
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var appeared = false

  /// Каждая услуга со своим градиентом, как обложки хайлайтов.
  private enum Tone {
    static let mobile = [Color(red: 1, green: 0.18, blue: 0.33), Color(red: 1, green: 0.58, blue: 0)]
    static let utilities = [Color(red: 1, green: 0.72, blue: 0), Color(red: 1, green: 0.23, blue: 0.19)]
    static let analytics = [Color(red: 0.48, green: 0.38, blue: 1), Color(red: 1, green: 0.18, blue: 0.57)]
    static let rates = [Color(red: 0, green: 0.78, blue: 0.65), Color(red: 0.12, green: 0.56, blue: 1)]
    static let piggy = [Color(red: 1, green: 0.38, blue: 0.55), Color(red: 0.98, green: 0.80, blue: 0.27)]
    static let split = [Color(red: 0.36, green: 0.42, blue: 1), Color(red: 0, green: 0.83, blue: 1)]
    static let internet = [Color(red: 0.16, green: 0.96, blue: 0.6), Color(red: 0, green: 0.62, blue: 0.99)]
  }

  var body: some View {
    ScrollView(.horizontal) {
      HStack(alignment: .top, spacing: 14) {
        Button(action: topUp) { bubble("Связь", "iphone.gen3", Tone.mobile, 0) }
          .accessibilityIdentifier("shortcut.mobile")
        NavigationLink {
          ProviderList(group: .utilities, open: pay).bankEntrance()
        } label: {
          bubble("ЖКХ", "house.fill", Tone.utilities, 1)
        }
        NavigationLink {
          AnalyticsView(bank: bank)
        } label: {
          bubble("Аналитика", "chart.bar.xaxis", Tone.analytics, 2)
        }
        NavigationLink {
          RatesView()
        } label: {
          bubble("Курсы", "dollarsign.arrow.circlepath", Tone.rates, 3)
        }
        NavigationLink {
          PiggyBankView(bank: bank)
        } label: {
          bubble("Копилка", "dollarsign.circle.fill", Tone.piggy, 4)
        }
        NavigationLink {
          SplitBillView(bank: bank)
        } label: {
          bubble("Разделить", "person.2.fill", Tone.split, 5)
        }
        NavigationLink {
          ProviderList(group: .internet, open: pay).bankEntrance()
        } label: {
          bubble("Интернет", "wifi", Tone.internet, 6)
        }
      }
      .padding(.horizontal, 22).padding(.vertical, 6)
    }
    .scrollIndicators(.hidden)
    .padding(.horizontal, -22)
    .buttonStyle(Depth3DStyle(tilt: 18))
    .onAppear { appeared = true }
  }

  private func bubble(_ title: String, _ symbol: String, _ tone: [Color], _ index: Int) -> some View {
    let gradient = LinearGradient(colors: tone, startPoint: .bottomLeading, endPoint: .topTrailing)
    return VStack(spacing: 7) {
      ZStack {
        Circle().fill(gradient).opacity(0.16).blur(radius: 8).offset(y: 4)
        Image(systemName: symbol)
          .font(.system(size: 20, weight: .semibold))
          .foregroundStyle(gradient)
          .frame(width: 56, height: 56)
          .background {
            Circle().fill(Ink.surface)
              .overlay(Circle().fill(gradient).opacity(0.10))
              .overlay(Circle().fill(LinearGradient(colors: [.white.opacity(0.18), .clear],
                                                     startPoint: .top, endPoint: .center)))
          }
          .padding(3)
          .overlay {
            Circle().trim(from: 0, to: appeared || reduce ? 1 : 0)
              .stroke(gradient, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
              .rotationEffect(.degrees(-90))
              .animation(reduce ? nil : .easeOut(duration: 0.6).delay(0.15 + Double(index) * 0.05),
                         value: appeared)
          }
      }
      .rotation3DEffect(.degrees(appeared || reduce ? 0 : -70), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
      .opacity(appeared || reduce ? 1 : 0)
      .animation(reduce ? nil : .spring(duration: 0.5, bounce: 0.35).delay(Double(index) * 0.04),
                 value: appeared)
      Text(title).font(.caption.weight(.medium)).lineLimit(1)
    }
    .frame(width: 70)
    .foregroundStyle(Color.primary)
  }
}
