import SwiftUI

struct ContentView: View {
    @State private var bank = Bank()
    @State private var transfer = false
    @State private var card = false
    @State private var journal = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    HStack {
                        Label("KNFinance", systemImage: "building.columns").font(.headline)
                        Spacer()
                        Menu {
                            ForEach(Profile.allCases, id: \.self) { p in Button(p.name) { bank.profile = p } }
                            Button("Личный журнал") { journal = true }
                        } label: { Image(systemName: "slider.horizontal.3").padding(8) }.accessibilityLabel("Демо-настройки")
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Доступный баланс").foregroundStyle(Ink.silver)
                        Text(money(bank.balance)).font(.largeTitle.bold()).monospacedDigit()
                        Text("\(bank.profile.name) · Локальное демо").font(.caption)
                    }
                    BankCard(profile: bank.profile, locked: bank.cardLocked) { card = true }
                    if bank.cardLocked { Label("Карта заблокирована", systemImage: "lock.fill") }
                    Button { transfer = true } label: {
                        Label("Перевести", systemImage: "arrow.up.right").primaryAction()
                    }.disabled(bank.problem != nil)
                    if let problem = bank.problem { Label(problem, systemImage: "exclamationmark.triangle") }
                    HStack {
                        Text("Последние операции").font(.headline)
                        Spacer()
                        NavigationLink("Все") { HistoryView(bank: bank) }
                    }
                    ForEach(bank.history.prefix(3)) { op in
                        OperationRow(op: op, profile: bank.profile)
                    }
                }.padding(22)
            }.background(Ink.background).foregroundStyle(Ink.white)
            .sheet(isPresented: $transfer) { TransferView(bank: bank) }
            .sheet(isPresented: $journal) { JournalView() }
            .sheet(isPresented: $card) {
                NavigationStack {
                    Form {
                        BankCard(profile: bank.profile, locked: bank.cardLocked) { }
                        Label(bank.cardLocked ? "Карта заблокирована" : "Карта активна", systemImage: bank.cardLocked ? "lock.fill" : "lock.open")
                        Section {
                            Button(bank.cardLocked ? "Разблокировать карту" : "Заблокировать карту") { bank.toggleCard() }
                        } footer: { Text("Блокировка действует на карточные операции. Переводы со счёта остаются доступны.") }
                    }.navigationTitle("Демо-карта").toolbar { Button("Готово") { card = false } }
                }
            }
        }.preferredColorScheme(.dark).tint(Ink.white).environment(\.locale, Locale(identifier: "ru_RU"))
    }
}
