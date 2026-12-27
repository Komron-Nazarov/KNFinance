//
//  JournalView.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import SwiftUI

struct JournalView: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  @AppStorage("ledger.v1") private var data = Data()
  @State private var editing: LedgerEntry?
  @State private var adding = false

  private func readEntries() throws -> [LedgerEntry] {
    data.isEmpty ? [] : try JSONDecoder().decode([LedgerEntry].self, from: data)
  }

  private func save(_ entry: LedgerEntry) throws {
    var entries = try readEntries()
    if let index = entries.firstIndex(where: { $0.id == entry.id }) {
      entries[index] = entry
    } else {
      entries.insert(entry, at: 0)
    }
    data = try JSONEncoder().encode(entries)
  }

  var body: some View {
    let entries = try? readEntries()
    Group {
      if let entries {
        ScrollView {
          VStack(alignment: .leading, spacing: 18) {
            summary(entries)
            SectionTitle("Записи")
            if entries.isEmpty { empty } else { list(entries) }
          }
          .padding(Space.screen).padding(.bottom, Space.belowBar)
        }
      } else {
        ContentUnavailableView("Не удалось прочитать журнал", systemImage: "exclamationmark.triangle")
          .frame(maxWidth: .infinity, maxHeight: .infinity)
      }
    }
    .background(Ink.background)
    .navigationTitle("Личный журнал")
    .toolbar {
      Button("Добавить", systemImage: "plus") { adding = true }
        .disabled(entries == nil)
    }
    .sheet(isPresented: $adding) { EntryForm(entry: nil, save: save) }
    .sheet(item: $editing) { EntryForm(entry: $0, save: save) }
  }

  private func amount(_ value: Decimal) -> String {
    hidesAmounts ? "••••••" : LedgerEntry.display(value)
  }

  private func summary(_ entries: [LedgerEntry]) -> some View {
    let income = entries.filter { $0.dirams > 0 }.reduce(Decimal.zero) { $0 + Decimal($1.dirams) }
    let spent = entries.filter { $0.dirams < 0 }.reduce(Decimal.zero) { $0 - Decimal($1.dirams) }
    return VStack(alignment: .leading, spacing: 18) {
      VStack(alignment: .leading, spacing: 4) {
        Text("Баланс журнала").font(.subheadline).opacity(0.65)
        Text(amount(income - spent))
          .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
          .lineLimit(1).minimumScaleFactor(0.5)
      }
      HStack(spacing: 24) {
        part("Доходы", amount(income), "arrow.down.left", Ink.positiveText)
        part("Расходы", amount(spent), "arrow.up.right", Ink.heroText)
      }
      Text("Ваши заметки о деньгах. На банковский счёт не влияют.").font(.caption).opacity(0.65)
    }
    .heroCard()
  }

  private func part(_ title: String, _ value: String, _ symbol: String, _ tint: Color) -> some View {
    VStack(alignment: .leading, spacing: 3) {
      Label(title, systemImage: symbol).font(.caption.weight(.medium)).foregroundStyle(tint)
      Text(value).font(.subheadline.weight(.semibold)).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.7)
    }
    .accessibilityElement(children: .combine)
  }

  private var empty: some View {
    VStack(spacing: 12) {
      MarkBadge(symbol: "book", size: 52, round: true)
      Text("Добавьте первый доход или расход.").font(.subheadline).foregroundStyle(Ink.secondary)
      Button("Добавить запись") { adding = true }
        .font(.subheadline.weight(.semibold)).frame(minHeight: 44)
    }
    .frame(maxWidth: .infinity).padding(20).card(Radius.panel)
  }

  private func list(_ entries: [LedgerEntry]) -> some View {
    LazyVStack(spacing: 0) {
      ForEach(entries) { entry in
        Button { editing = entry } label: { row(entry) }.buttonStyle(.plain)
        if entry.id != entries.last?.id { RowDivider() }
      }
    }
    .card(Radius.panel)
  }

  private func row(_ entry: LedgerEntry) -> some View {
    let income = entry.dirams > 0
    return HStack(spacing: 14) {
      MarkBadge(symbol: income ? "arrow.down.left" : "arrow.up.right", size: 36)
      VStack(alignment: .leading, spacing: 1) {
        Text(entry.note).font(.subheadline.weight(.semibold)).lineLimit(2)
        Text(entry.date, style: .date).font(.caption).foregroundStyle(Ink.secondary)
      }
      Spacer(minLength: 8)
      Text((income && !hidesAmounts ? "+" : "") + amount(Decimal(entry.dirams)))
        .font(.subheadline.weight(.semibold)).monospacedDigit()
        .foregroundStyle(income ? Ink.positiveText : Color.primary)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
    .accessibilityHint("Изменить запись")
  }
}

private struct EntryForm: View {
  @Environment(\.dismiss) private var dismiss
  let entry: LedgerEntry?
  let save: (LedgerEntry) throws -> Void
  @State private var note: String
  @State private var amount: String
  @State private var income: Bool
  @State private var failed = false

  init(entry: LedgerEntry?, save: @escaping (LedgerEntry) throws -> Void) {
    self.entry = entry
    self.save = save
    _note = State(initialValue: entry?.note ?? "")
    _amount = State(initialValue: entry.map { NSDecimalNumber(decimal: abs(Decimal($0.dirams)) / 100).stringValue } ?? "")
    _income = State(initialValue: (entry?.dirams ?? -1) > 0)
  }

  private var title: String { note.trimmingCharacters(in: .whitespacesAndNewlines) }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          Picker("Тип", selection: $income) {
            Text("Расход").tag(false)
            Text("Доход").tag(true)
          }
          .pickerStyle(.segmented)
          SectionTitle("Сумма")
          AmountField(text: $amount, identifier: "journal.amount")
          if !amount.isEmpty && LedgerEntry.parseAmount(amount) == nil {
            Text("Введите положительную сумму, до двух цифр после запятой.")
              .font(.footnote).foregroundStyle(Ink.warning)
          }
          SectionTitle("Назначение")
          TextInputCard(placeholder: income ? "Например, зарплата" : "Например, продукты", text: $note)
        }
        .padding(Space.screen)
      }
      .scrollDismissesKeyboard(.interactively)
      .background(Ink.background)
      .navigationTitle(entry == nil ? "Новая запись" : "Изменить запись")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Отмена") { dismiss() } }
      }
      .bottomAction("Сохранить", disabled: title.isEmpty || LedgerEntry.parseAmount(amount) == nil,
                    action: submit)
      .alert("Не удалось сохранить запись", isPresented: $failed) { Button("Закрыть") {} }
    }
  }

  private func submit() {
    guard let value = LedgerEntry.parseAmount(amount) else { return }
    var item = entry ?? LedgerEntry(note: "", dirams: 0)
    item.note = title
    item.dirams = income ? value : -value
    do {
      try save(item)
      dismiss()
    } catch { failed = true }
  }
}
