//
//  TransferView.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import SwiftUI

extension View {
  func primaryAction() -> some View {
    self.font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity)
      .padding(.vertical, 14).background(Ink.red, in: .rect(cornerRadius: 14))
  }
}

struct OperationRow: View {
  let op: Operation
  let profile: Profile
  var body: some View {
    NavigationLink {
      ScrollView { Receipt(op: op, profile: profile).padding() }.navigationTitle("Квитанция")
    } label: {
      ViewThatFits(in: .horizontal) {
        HStack {
          name
          Spacer()
          amount
        }
        VStack(alignment: .leading) {
          name
          amount
        }
      }.frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 6).contentShape(
        Rectangle())
    }.buttonStyle(.plain)
  }
  var name: some View {
    HStack {
      Image(systemName: symbol).frame(width: 34, height: 34).background(Ink.surface, in: Circle())
        .accessibilityHidden(true)
      VStack(alignment: .leading) {
        Text(op.counterparty(profile)).font(.headline)
        Text(op.time, format: .dateTime.day().month(.abbreviated).hour().minute()).font(.caption)
          .foregroundStyle(Color.secondary)
      }
    }
  }
  private var symbol: String {
    if op.recipient == "shop" { return "bag" }
    if op.sender == "shop" { return "arrow.uturn.backward" }
    if op.sender == "cash" { return "plus.circle" }
    return op.recipient == profile.rawValue ? "arrow.down.left" : "arrow.up.right"
  }
  var amount: some View {
    Text((op.signed(profile) > 0 ? "+" : "") + money(op.signed(profile))).monospacedDigit()
  }
}

struct HistoryView: View {
  private enum Direction: String, CaseIterable {
    case all = "Все"
    case incoming = "Входящие"
    case outgoing = "Исходящие"
  }
  @State private var direction = Direction.all
  @State private var query = ""
  let bank: Bank
  var body: some View {
    let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let matches = bank.history.filter {
      let incoming = $0.recipient == bank.profile.rawValue
      return (direction == .all || (direction == .incoming) == incoming)
        && (search.isEmpty
          || [$0.title, $0.counterparty(bank.profile), money($0.amount), $0.id].joined(
            separator: " "
          )
          .localizedCaseInsensitiveContains(search))
    }
    let groups = Dictionary(grouping: matches) { Calendar.current.startOfDay(for: $0.time) }
    let incoming = bank.history.filter { $0.recipient == bank.profile.rawValue }.count
    List {
      VStack(alignment: .leading, spacing: 12) {
        Text("Движение по счёту").font(.headline)
        GeometryReader { proxy in
          let share = CGFloat(incoming) / CGFloat(max(1, bank.history.count))
          ZStack(alignment: .leading) {
            Capsule().fill(bank.history.isEmpty ? Color.secondary.opacity(0.2) : Ink.red)
            Rectangle().fill(.primary).frame(width: proxy.size.width * share)
          }.clipShape(Capsule())
        }.frame(height: 8).accessibilityHidden(true)
        HStack {
          Label("Входящие · \(incoming)", systemImage: "arrow.down.left")
          Spacer()
          Label("Исходящие · \(bank.history.count - incoming)", systemImage: "arrow.up.right")
        }.font(.caption.weight(.medium))
        Picker("Направление", selection: $direction) {
          ForEach(Direction.allCases, id: \.self) { Text($0.rawValue).tag($0) }
        }.pickerStyle(.segmented)
      }.padding(.vertical, 8).listRowBackground(Ink.surface)
      if matches.isEmpty {
        Text(search.isEmpty ? "Пока нет операций" : "Операций по запросу не найдено")
          .foregroundStyle(.secondary)
      }
      ForEach(groups.keys.sorted(by: >), id: \.self) { day in
        Section {
          ForEach(groups[day] ?? []) { op in OperationRow(op: op, profile: bank.profile) }
        } header: {
          Text(day, format: .dateTime.day().month(.wide).year())
        }
      }
    }.scrollContentBackground(.hidden).background(Ink.background).navigationTitle("История")
      .searchable(
        text: $query, placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Имя, сумма или операция"
      )
  }
}

struct Receipt: View {
  let op: Operation
  let profile: Profile
  var includeAmount = true
  private var date: String {
    op.time.formatted(
      .dateTime.locale(Locale(identifier: "ru_RU")).day().month(.wide).year().hour().minute())
  }
  var body: some View {
    VStack(alignment: .leading, spacing: 18) {
      if includeAmount {
        Text(money(op.signed(profile))).font(.largeTitle.bold()).monospacedDigit()
      }
      Label("Операция выполнена", systemImage: "checkmark.circle.fill").font(.headline)
      Text("Демо-квитанция KNFinance").foregroundStyle(Color.secondary)
      LabeledContent(
        op.sender == profile.rawValue ? "Получатель" : "Отправитель",
        value: op.counterparty(profile))
      LabeledContent("Дата и время", value: date)
      Text(op.id).font(.caption.monospaced()).textSelection(.enabled)
      ShareLink(
        item:
          "Демо-квитанция KNFinance\n\(op.title) · \(money(op.amount))\n\(Profile(rawValue: op.sender)?.name ?? op.title) → \(Profile(rawValue: op.recipient)?.name ?? op.title)\n\(date)\n\(op.id)"
      ) {
        Label("Поделиться", systemImage: "square.and.arrow.up")
      }
    }.frame(maxWidth: .infinity, alignment: .leading)
  }
}

struct TransferView: View {
  let bank: Bank
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var input = ""
  @State private var recipient: Profile?
  @State private var reviewing = false
  @State private var waiting = false
  @State private var receipt: Operation?
  @State private var error: String?
  init(bank: Bank, qr: PaymentQR? = nil) {
    self.bank = bank
    _recipient = State(initialValue: qr?.recipient)
    _input = State(
      initialValue: qr?.amount.map { String(format: "%lld,%02lld", $0 / 100, $0 % 100) } ?? "")
  }
  private var amount: Int64? { LedgerEntry.parseAmount(input) }
  private var validation: String? {
    guard !input.isEmpty else { return "Введите сумму перевода." }
    guard let amount else { return "Введите положительную сумму с точностью до двух знаков." }
    return amount > bank.balance ? "Недостаточно средств." : nil
  }
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          if reviewing {
            Text(money(receipt?.amount ?? amount ?? 0)).font(.largeTitle.bold()).monospacedDigit()
            if let receipt {
              Receipt(op: receipt, profile: bank.profile, includeAmount: false).transition(.opacity)
            } else {
              LabeledContent("Получатель", value: bank.profile.other.name)
              LabeledContent("Комиссия", value: money(0))
              LabeledContent("Итого к списанию", value: money(amount ?? 0))
              if let error { Label(error, systemImage: "exclamationmark.circle") }
              if waiting {
                ProgressView("Отправляем перевод…")
              } else if bank.pending != nil {
                Button("К счёту") { dismiss() }
              } else {
                Button(action: confirm) { Text("Подтвердить").primaryAction() }
              }
            }
          } else {
            Picker("Получатель", selection: $recipient) {
              Text("Выбрать").tag(Optional<Profile>.none)
              Text(bank.profile.other.name).tag(Optional(bank.profile.other))
            }.pickerStyle(.menu).accessibilityIdentifier("recipient")
            TextField("Сумма в сомони", text: $input).font(.title).keyboardType(.decimalPad)
              .padding().background(Ink.surface, in: .rect(cornerRadius: 12))
            LabeledContent("Комиссия", value: money(0))
            if let validation {
              Label(validation, systemImage: "info.circle").font(.footnote)
            } else if let amount {
              Text("После перевода останется " + money(bank.balance - amount)).monospacedDigit()
                .accessibilityIdentifier("projection")
            }
            Button {
              error = nil
              reviewing = true
            } label: {
              Text("Продолжить").primaryAction()
            }
            .disabled(validation != nil || recipient == nil).opacity(
              validation == nil && recipient != nil ? 1 : 0.55)
          }
        }.padding(22)
      }.frame(maxWidth: .infinity).background(Ink.background)
        .navigationTitle(receipt != nil ? "Квитанция" : reviewing ? "Подтверждение" : "Перевод")
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button(reviewing && receipt == nil && bank.pending == nil ? "Назад" : "Закрыть") {
              if reviewing && receipt == nil && bank.pending == nil {
                reviewing = false
              } else {
                dismiss()
              }
            }.disabled(waiting)
          }
        }
    }.interactiveDismissDisabled(waiting)
      .onChange(of: bank.recovered) { _, op in
        if let op {
          reviewing = true
          receipt = op
          bank.recovered = nil
        }
      }
  }
  private func confirm() {
    guard !waiting, receipt == nil, let amount, let recipient else { return }
    waiting = true
    Task {
      defer { waiting = false }
      do {
        let result = try await bank.submit(amount: amount, recipient: recipient)
        withAnimation(reduce ? nil : .easeOut(duration: 0.24)) { receipt = result }
      } catch { self.error = error.localizedDescription }
    }
  }
}
