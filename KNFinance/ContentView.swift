import SwiftUI

private enum BankTab { case home, card, history, profile }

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
  @State private var tab = BankTab.home
  @AppStorage("appearance.theme") private var theme = AppTheme.system
  @State private var page = 0
  private var card: CardKind { .at(page) }
  @State private var historyRoot = UUID()

  private var accountContext: String {
    bank.profile.rawValue + (bank.remote ? "@" + bank.address : "@local")
  }

  private var home: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 22) {
        Label("KNFinance", systemImage: "building.columns").font(.headline)
        VStack(alignment: .leading, spacing: 5) {
          Text("Доступный баланс").foregroundStyle(Color.secondary)
          Text(bank.remote && !bank.hasSnapshot ? "—" : money(bank.balance)).font(
            .largeTitle.bold()
          ).monospacedDigit().accessibilityIdentifier("balance")
          Text(bank.profile.name + (bank.remote ? " · Демо API" : " · Локальное демо")).font(
            .caption)
        }
        CardCarousel(bank: bank, page: $page) { tab = .card }.padding(.horizontal, -22)
        if bank.isLocked(card) { Label("Карта заблокирована", systemImage: "lock.fill") }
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
          Button("Все") {
            historyRoot = UUID()
            tab = .history
          }
        }
        ForEach(bank.history.prefix(3)) { op in
          OperationRow(op: op, profile: bank.profile)
        }
      }.padding(22)
    }.background(Ink.background).foregroundStyle(Color.primary)
  }

  var body: some View {
    TabView(selection: $tab) {
      NavigationStack { home }
        .tabItem { Label("Главная", systemImage: "house") }.tag(BankTab.home)
      NavigationStack {
        ScrollView {
          VStack(alignment: .leading, spacing: 18) {
            CardCarousel(bank: bank, page: $page)
            VStack(alignment: .leading, spacing: 14) {
              Label(
                bank.isLocked(card) ? "Карта заблокирована" : "Карта активна",
                systemImage: bank.isLocked(card) ? "lock.fill" : "lock.open")
              Divider()
              LabeledContent("Владелец", value: bank.profile.name)
              Button(bank.isLocked(card) ? "Разблокировать карту" : "Заблокировать карту") {
                bank.toggleCard(card)
              }.buttonStyle(.bordered)
            }.padding().frame(maxWidth: .infinity, alignment: .leading)
              .background(Ink.surface, in: .rect(cornerRadius: 18)).padding(.horizontal)
            Text("Блокировка действует на карточные операции. Переводы со счёта остаются доступны.")
              .font(.footnote).foregroundStyle(.secondary).padding(.horizontal)
          }.padding(.vertical)
        }.background(Ink.background).navigationTitle("Карта")
      }.tabItem { Label("Карта", systemImage: "creditcard") }.tag(BankTab.card)
      NavigationStack { HistoryView(bank: bank) }.id(historyRoot)
        .tabItem { Label("История", systemImage: "clock.arrow.circlepath") }.tag(BankTab.history)
      NavigationStack {
        List {
          Section {
            LabeledContent("Демопрофиль", value: bank.profile.name)
            LabeledContent("Режим", value: bank.remote ? "Демо API" : "На устройстве")
          }
          Section("Оформление") {
            Picker("Тема", selection: $theme) {
              ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
            }.pickerStyle(.menu).accessibilityIdentifier("theme")
          }
          Section {
            NavigationLink {
              JournalView()
            } label: {
              Label("Личный журнал", systemImage: "book")
            }
            Button {
              settings = true
            } label: {
              Label("Демо-настройки", systemImage: "slider.horizontal.3")
            }
          }
        }.navigationTitle("Профиль")
      }.tabItem { Label("Профиль", systemImage: "person.crop.circle") }.tag(BankTab.profile)
    }
    .id(accountContext)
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
    .task(id: "\(bank.address)/\(bank.profile.rawValue)/\(bank.remote)/\(phase)") {
      guard phase == .active, bank.remote else { return }
      while !Task.isCancelled {
        await bank.refresh()
        do { try await Task.sleep(for: .seconds(2)) } catch { return }
      }
    }.sensoryFeedback(.success, trigger: bank.feedback)
    .preferredColorScheme(theme.scheme).tint(.primary).environment(
      \.locale, Locale(identifier: "ru_RU"))
  }
}
