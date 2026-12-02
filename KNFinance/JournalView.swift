import SwiftUI

struct JournalView: View {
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
        NavigationStack {
            Group {
                if let entries = try? readEntries() {
                    List {
                        Section("Баланс") {
                            Text(LedgerEntry.display(entries.reduce(Decimal.zero) { $0 + Decimal($1.dirams) }))
                                .font(.largeTitle.bold())
                        }
                        Section("История операций") {
                            if entries.isEmpty {
                                Text("Добавьте первый доход или расход.").foregroundStyle(.secondary)
                            }
                            ForEach(entries) { entry in
                                Button { editing = entry } label: {
                                    HStack {
                                        VStack(alignment: .leading) {
                                            Text(entry.note)
                                            Text(entry.date, style: .date).font(.caption).foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Text(LedgerEntry.display(Decimal(entry.dirams))).monospacedDigit()
                                    }
                                }.buttonStyle(.plain)
                            }
                        }
                    }
                } else {
                    ContentUnavailableView("Не удалось прочитать журнал", systemImage: "exclamationmark.triangle")
                }
            }
            .navigationTitle("Личный журнал")
            .toolbar {
                Button("Добавить", systemImage: "plus") { adding = true }
                    .disabled((try? readEntries()) == nil)
            }
            .sheet(isPresented: $adding) { EntryForm(entry: nil, save: save) }
            .sheet(item: $editing) { EntryForm(entry: $0, save: save) }
        }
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

    var body: some View {
        NavigationStack {
            Form {
                Picker("Тип", selection: $income) {
                    Text("Расход").tag(false)
                    Text("Доход").tag(true)
                }.pickerStyle(.segmented)
                TextField("Назначение", text: $note)
                TextField("Сумма в сомони", text: $amount).keyboardType(.decimalPad)
                if !amount.isEmpty && LedgerEntry.parseAmount(amount) == nil {
                    Text("Введите положительную сумму, до двух цифр после запятой.").font(.footnote)
                }
            }
            .navigationTitle(entry == nil ? "Новая операция" : "Изменить операцию")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Отмена") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") {
                        guard let value = LedgerEntry.parseAmount(amount) else { return }
                        var item = entry ?? LedgerEntry(note: "", dirams: 0)
                        item.note = note.trimmingCharacters(in: .whitespacesAndNewlines)
                        item.dirams = income ? value : -value
                        do { try save(item); dismiss() } catch { failed = true }
                    }.disabled(note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || LedgerEntry.parseAmount(amount) == nil)
                }
            }
            .alert("Не удалось сохранить операцию", isPresented: $failed) { Button("Закрыть") {} }
        }
    }
}
