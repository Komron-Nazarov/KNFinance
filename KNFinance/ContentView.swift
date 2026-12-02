import SwiftUI

struct ContentView: View {
  @State private var bank: Bank
  init() {
    #if DEBUG
      let suite = ProcessInfo.processInfo.environment["KN_UI_SUITE"].flatMap(
        UserDefaults.init(suiteName:))
      _bank = State(initialValue: Bank(defaults: suite ?? .standard))
    #else
      _bank = State(initialValue: Bank())
    #endif
  }
  @Environment(\.scenePhase) private var phase
  @State private var settings = false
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
              Button("Демо-настройки") { settings = true }
              Button("Личный журнал") { journal = true }
            } label: {
              Image(systemName: "slider.horizontal.3").padding(8)
            }.accessibilityLabel("Демо-настройки")
          }
          VStack(alignment: .leading, spacing: 5) {
            Text("Доступный баланс").foregroundStyle(Ink.silver)
            Text(bank.remote && !bank.hasSnapshot ? "—" : money(bank.balance)).font(
              .largeTitle.bold()
            ).monospacedDigit().accessibilityIdentifier("balance")
            Text(bank.profile.name + (bank.remote ? " · Демо API" : " · Локальное демо")).font(
              .caption)
          }
          BankCard(profile: bank.profile, locked: bank.cardLocked) { card = true }
          if bank.cardLocked { Label("Карта заблокирована", systemImage: "lock.fill") }
          Button {
            transfer = true
          } label: {
            Label("Перевести", systemImage: "arrow.up.right").primaryAction()
          }.accessibilityIdentifier("transfer").disabled(
            !bank.ready || bank.pending != nil || bank.sending)
          if bank.pending != nil { Label("Ожидаем подтверждения сервера", systemImage: "clock") }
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
        .alert(
          "Перевод отклонён",
          isPresented: Binding(
            get: { bank.declined != nil }, set: { if !$0 { bank.declined = nil } })
        ) {
          Button("Закрыть") { bank.declined = nil }
        } message: {
          Text(bank.declined ?? "")
        }
        .sheet(isPresented: $settings) { DemoSettings(bank: bank) }
        .sheet(
          item: Binding(get: { transfer ? nil : bank.recovered }, set: { bank.recovered = $0 })
        ) { op in
          ScrollView { Receipt(op: op, profile: bank.profile).padding() }.presentationDragIndicator(
            .visible)
        }
        .sheet(isPresented: $transfer) { TransferView(bank: bank) }
        .sheet(isPresented: $journal) { JournalView() }
        .sheet(isPresented: $card) {
          NavigationStack {
            Form {
              BankCard(profile: bank.profile, locked: bank.cardLocked) {}
              Label(
                bank.cardLocked ? "Карта заблокирована" : "Карта активна",
                systemImage: bank.cardLocked ? "lock.fill" : "lock.open")
              Section {
                Button(bank.cardLocked ? "Разблокировать карту" : "Заблокировать карту") {
                  bank.toggleCard()
                }
              } footer: {
                Text(
                  "Блокировка действует на карточные операции. Переводы со счёта остаются доступны."
                )
              }
            }.navigationTitle("Демо-карта").toolbar { Button("Готово") { card = false } }
          }
        }
    }.task(id: "\(bank.address)/\(bank.profile.rawValue)/\(bank.remote)/\(phase)") {
      guard phase == .active, bank.remote else { return }
      while !Task.isCancelled {
        await bank.refresh()
        do { try await Task.sleep(for: .seconds(2)) } catch { return }
      }
    }.sensoryFeedback(.success, trigger: bank.feedback)
      .preferredColorScheme(.dark).tint(Ink.white).environment(
        \.locale, Locale(identifier: "ru_RU"))
  }
}
