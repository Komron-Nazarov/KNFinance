//
//  ContentView.swift
//  KNFinance
//
//  Created by Komron Nazarov on 29/11/26.
//

import SwiftUI

struct ContentView: View {
  @State private var bank: Bank
  init() {
    #if DEBUG
      let suite = ProcessInfo.processInfo.environment["KN_UI_SUITE"].flatMap(
        UserDefaults.init(suiteName:))
      _bank = State(initialValue: Bank(defaults: suite ?? .standard))
      _hideBalance = AppStorage(wrappedValue: false, "home.hideBalance", store: suite ?? .standard)
    #else
      _bank = State(initialValue: Bank())
    #endif
  }
  @Environment(\.scenePhase) private var phase
  @State private var afterMenu: (() -> Void)?
  @State private var menu = false
  @State private var qrDraft: PaymentQR?
  @State private var scanner = false
  @State private var requestedPage: ServicePage?
  @State private var profileRoot = UUID()
  @State private var servicesPath: [ServicePage] = []
  @Environment(\.accessibilityReduceMotion) private var reduce
  @AppStorage("home.recentCount") private var recentCount = 3
  @State private var settings = false
  @State private var transfer = false
  @State private var tab = BankTab.home
  @AppStorage("appearance.theme") private var theme = AppTheme.system
  @State private var showingCard = false
  @State private var backVisible = false
  @State private var page = 0
  private var card: CardKind { .at(page) }
  @State private var historyRoot = UUID()

  private var accountContext: String {
    bank.profile.rawValue + (bank.remote ? "@" + bank.address : "@local")
  }

  @AppStorage("home.hideBalance") private var hideBalance = false

  private var home: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        HStack(spacing: 4) {
          Button {
            tab = .profile
          } label: {
            HStack {
              Image(systemName: "person.crop.circle.fill").font(.title)
              VStack(alignment: .leading) {
                Text(bank.profile.name).font(.headline)
                Text(bank.remote ? "KNFinance · Демо API" : "KNFinance · Локальное демо").font(
                  .caption2
                ).foregroundStyle(.secondary)
              }
            }
          }.accessibilityLabel("Профиль").accessibilityIdentifier("header.profile")
          Spacer()
          NavigationLink {
            HistoryView(bank: bank)
          } label: {
            Image(systemName: "magnifyingglass").frame(width: 44, height: 44)
          }.accessibilityLabel("Поиск операций")
          Button {
            requestedPage = .help
            tab = .more
          } label: {
            Image(systemName: "questionmark.bubble").frame(width: 44, height: 44)
          }.accessibilityLabel("Помощь")
          NavigationLink {
            AccountUpdates(bank: bank)
          } label: {
            Image(systemName: "bell").frame(width: 44, height: 44)
          }.accessibilityLabel("Уведомления")
          Button {
            showMenu(true)
          } label: {
            Image(systemName: "line.3.horizontal").frame(width: 44, height: 44)
          }
          .accessibilityLabel("Открыть меню")
        }
        accountOverview
        if bank.pending != nil { Label("Ожидаем подтверждения сервера", systemImage: "clock") }
        if let problem = bank.problem { Label(problem, systemImage: "exclamationmark.triangle") }
        GoalCard(profile: bank.profile, defaults: bank.defaults).id(bank.profile)
        HStack {
          Text("Последние операции").font(.headline)
          Spacer()
          Button("Все операции") {
            historyRoot = UUID()
            tab = .history
          }
        }
        ForEach(bank.history.prefix(max(1, min(5, recentCount)))) { op in
          OperationRow(op: op, profile: bank.profile)
        }
      }.padding(22)
    }.background(Ink.background).foregroundStyle(Color.primary)
  }

  private var accountOverview: some View {
    VStack(alignment: .leading, spacing: 20) {
      VStack(alignment: .leading, spacing: 2) {
        HStack {
          Text("Доступный баланс").foregroundStyle(.secondary)
          Button {
            hideBalance.toggle()
          } label: {
            Image(systemName: hideBalance ? "eye.slash" : "eye").frame(width: 44, height: 44)
          }.accessibilityLabel(hideBalance ? "Показать баланс" : "Скрыть баланс")
            .accessibilityIdentifier("home.eye")
        }
        Text(
          hideBalance ? "••••••" : bank.remote && !bank.hasSnapshot ? "—" : money(bank.balance)
        )
        .font(.largeTitle.bold()).monospacedDigit().accessibilityIdentifier("balance")
      }
      CardCarousel(bank: bank, page: $page) { showingCard = true }.padding(.horizontal, -22)
      if bank.isLocked(card) { Label("Карта заблокирована", systemImage: "lock.fill") }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 8) { quickActions }
        VStack(spacing: 8) { quickActions }
      }
    }
    .background {
      CardBackdrop(kind: card, locked: bank.isLocked(card))
        .id(card).transition(.opacity)
        .padding(.horizontal, -22)
    }
  }

  @ViewBuilder private var quickActions: some View {
    Button {
      transfer = true
    } label: {
      quickLabel("Перевести", "arrow.up.right", primary: true)
    }
    .accessibilityIdentifier("transfer").disabled(
      !bank.ready || bank.pending != nil || bank.sending)
    NavigationLink {
      ReceiveQR(profile: bank.profile)
    } label: {
      quickLabel("Получить", "arrow.down.left")
    }
    Button {
      scanner = true
    } label: {
      quickLabel("По QR", "qrcode.viewfinder")
    }
  }

  private func quickLabel(_ title: String, _ icon: String, primary: Bool = false) -> some View {
    VStack(spacing: 6) {
      Image(systemName: icon).font(.headline)
      Text(title).font(.subheadline.weight(.semibold)).fixedSize(horizontal: true, vertical: false)
    }.padding(10).frame(maxWidth: .infinity)
      .foregroundStyle(primary ? Color.white : Color.primary)
      .background(primary ? Ink.red : Ink.surface, in: .rect(cornerRadius: 14))
  }

  private func flipCard() {
    withAnimation(reduce ? nil : .easeInOut(duration: 0.48)) { backVisible.toggle() }
  }

  private var cardDetails: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        CardCarousel(bank: bank, page: $page, backVisible: backVisible, open: flipCard)
          .background {
            CardBackdrop(kind: card, locked: bank.isLocked(card))
              .id(card).transition(.opacity)
          }
        Button(action: flipCard) {
          Label(
            backVisible ? "Показать лицевую сторону" : "Перевернуть карту",
            systemImage: "arrow.triangle.2.circlepath")
        }.buttonStyle(.bordered).frame(maxWidth: .infinity)
          .onChange(of: page) { backVisible = false }
          .onDisappear { backVisible = false }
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
  }

  var body: some View {
    VStack(spacing: 0) {
      TabView(selection: $tab) {
        NavigationStack { home.navigationDestination(isPresented: $showingCard) { cardDetails } }
          .toolbar(.hidden, for: .tabBar).tabItem { Label("Главная", systemImage: "house") }.tag(
            BankTab.home)
        NavigationStack {
          TransferHub(bank: bank, send: { transfer = true }, scan: { scanner = true })
        }.toolbar(.hidden, for: .tabBar).tabItem {
          Label("Переводы", systemImage: "arrow.left.arrow.right")
        }.tag(BankTab.transfers)
        NavigationStack { HistoryView(bank: bank) }.id(historyRoot)
          .toolbar(.hidden, for: .tabBar).tabItem {
            Label("История", systemImage: "clock.arrow.circlepath")
          }.tag(BankTab.history)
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
        }.id(profileRoot).toolbar(.hidden, for: .tabBar).tabItem {
          Label("Профиль", systemImage: "person.crop.circle")
        }.tag(
          BankTab.profile)
        Services(
          bank: bank, path: $servicesPath, theme: $theme, scan: { scanner = true },
          configure: { settings = true }
        )
        .task(id: requestedPage) {
          guard let requestedPage else { return }
          servicesPath = [requestedPage]
          self.requestedPage = nil
        }
        .toolbar(.hidden, for: .tabBar).tabItem { Label("Ещё", systemImage: "ellipsis.circle") }
        .tag(
          BankTab.more)
      }
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      BankNavigationBar(selection: $tab) { scanner = true }
    }
    .fullScreenCover(
      isPresented: $menu,
      onDismiss: {
        let action = afterMenu
        afterMenu = nil
        action?()
      }
    ) { drawer.presentationBackground(.clear) }
    .sheet(isPresented: $scanner, onDismiss: { if qrDraft != nil { transfer = true } }) {
      ScanQR(bank: bank) {
        qrDraft = $0
        scanner = false
      }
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
    .sheet(isPresented: $transfer, onDismiss: { qrDraft = nil }) {
      TransferView(bank: bank, qr: qrDraft)
    }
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

  private func showMenu(_ visible: Bool) {
    withAnimation(reduce ? nil : .easeOut(duration: 0.22)) { menu = visible }
  }

  private var drawer: some View {
    GeometryReader { geometry in
      ZStack(alignment: .trailing) {
        Color.black.opacity(0.4).ignoresSafeArea().onTapGesture { showMenu(false) }
          .accessibilityHidden(true)
        VStack(alignment: .leading) {
          HStack {
            Text("KNFinance").font(.title2.bold())
            Spacer()
            Button {
              showMenu(false)
            } label: {
              Image(systemName: "xmark").frame(width: 44, height: 44)
            }.accessibilityLabel("Закрыть меню")
          }.padding(.horizontal)
          ScrollView {
            VStack(alignment: .leading, spacing: 2) {
              menuRow("Профиль", "person.crop.circle") {
                profileRoot = UUID()
                tab = .profile
              }
              menuRow("QR-сканер", "qrcode.viewfinder") { scanner = true }
              Divider()
              ForEach(ServicePage.allCases, id: \.self) { page in
                menuRow(page.rawValue, page.icon) {
                  requestedPage = page
                  tab = .more
                }
              }
              menuRow("Ещё", "ellipsis.circle") {
                servicesPath = []
                tab = .more
              }
            }.padding(.horizontal)
          }
        }.padding(.vertical).frame(width: min(340, geometry.size.width * 0.84))
          .background(Ink.background.ignoresSafeArea()).transition(.move(edge: .trailing))
      }.accessibilityAction(.escape) { showMenu(false) }
    }
  }

  private func menuRow(_ title: String, _ icon: String, action: @escaping () -> Void) -> some View {
    Button {
      afterMenu = action
      showMenu(false)
    } label: {
      Label(title, systemImage: icon).frame(maxWidth: .infinity, alignment: .leading).padding(
        .vertical, 13
      ).contentShape(Rectangle())
    }
  }
}
