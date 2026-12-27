//
//  ContentView.swift
//  KNFinance
//
//  Created by Komron Nazarov on 29/11/26.
//

import SwiftUI

struct ContentView: View {
  @State private var bank: Bank
  @State private var lock: AppLock
  init() {
    #if DEBUG
      let suiteName = ProcessInfo.processInfo.environment["KN_UI_SUITE"]
      let suite = suiteName.flatMap(UserDefaults.init(suiteName:))
      _bank = State(initialValue: Bank(defaults: suite ?? .standard, showcase: suite == nil))
      _hideBalance = AppStorage(wrappedValue: false, "home.hideBalance", store: suite ?? .standard)
      let service = "com.knfinance.lock" + (suiteName.map { "." + $0 } ?? "")
      _lock = State(initialValue: AppLock(defaults: suite ?? .standard, store: KeychainStore(service: service)))
    #else
      _bank = State(initialValue: Bank(showcase: true))
      _lock = State(initialValue: AppLock(defaults: .standard, store: KeychainStore(service: "com.knfinance.lock")))
    #endif
  }
  @Environment(\.scenePhase) private var phase
  @Environment(\.colorScheme) private var colorScheme
  @State private var qrDraft: PaymentQR?
  @State private var scanner = false
  @State private var servicesPath: [ServicePage] = []
  @Environment(\.accessibilityReduceMotion) private var reduce
  @AppStorage("home.recentCount") private var recentCount = 3
  @AppStorage("home.showShortcuts") private var showShortcuts = true
  @AppStorage("home.showSpending") private var showSpending = true
  @AppStorage("home.showGoal") private var showGoal = true
  @State private var settings = false
  @State private var transfer = false
  @State private var tab = BankTab.home
  @AppStorage("appearance.theme") private var theme = AppTheme.system
  @State private var showingCard = false
  @State private var introFinished = false
  @State private var offerPIN = false
  @State private var askingConsent = false
  @State private var newPIN = false
  @State private var cover = SecurityCover()
  @State private var dock = DockVisibility()
  /// Профиль и вложенные страницы открываются без нижней панели, назад ведёт кнопка или жест.
  private var dockHidden: Bool { tab == .profile || dock.pushed }
  @State private var paymentDraft: PaymentDraft?
  /// Главная оживает только после заставки и разблокировки.
  private var contentReady: Bool { introFinished && !lock.isLocked }
  @State private var introProgress: CGFloat = 0
  @State private var introGlint = false
  @State private var backVisible = false
  @State private var revealDetails = false
  @State private var page = 0
  /// Значение для анимации «накрутки» баланса (в тех же единицах, что и bank.balance).
  @State private var counted: Double = 0
  private var card: CardKind { .at(page) }

  private var isUITesting: Bool {
    ProcessInfo.processInfo.environment["KN_UI_SUITE"] != nil
  }

  private var accountContext: String {
    bank.profile.rawValue + (bank.remote ? "@" + bank.address : "@local")
  }

  @AppStorage("home.hideBalance") private var hideBalance = false
  @AppStorage("features.shakeToHide") private var shakeToHide = true

  private var home: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        homeHeader.bankEntrance(when: contentReady)
        accountOverview
        homeNotices
        homeWidgets
        homeOperations
      }
      .padding(Space.screen)
      // Запас снизу: контент не прячется под док и кнопку QR.
      .padding(.bottom, Space.belowBar)
    }.background(Ink.background).foregroundStyle(Color.primary)
  }

  /// Повтор имеет смысл только в режиме сервера.
  private var retry: (() async -> Void)? {
    guard bank.remote else { return nil }
    let bank = bank
    return { await bank.refresh() }
  }

  @ViewBuilder private var homeNotices: some View {
    if bank.pending != nil {
      ProblemBanner(text: "Ожидаем подтверждения сервера", symbol: "clock")
    }
    if let problem = bank.problem {
      ProblemBanner(text: problem, retry: retry)
    }
  }

  @ViewBuilder private var homeWidgets: some View {
    if showShortcuts {
      HomeShortcuts(
        bank: bank, topUp: { paymentDraft = PaymentDraft() }, pay: { paymentDraft = $0 }
      ).bankEntrance(when: contentReady, delay: 0.48)
    }
    if showSpending {
      NavigationLink {
        AnalyticsView(bank: bank).pushedScreen()
      } label: {
        SpendingSummaryCard(bank: bank)
      }
      .depthScroll().buttonStyle(Depth3DStyle(tilt: 8)).bankEntrance(when: contentReady, delay: 0.5)
    }
    if showGoal {
      GoalCard(profile: bank.profile, defaults: bank.defaults).id(bank.profile)
        .depthScroll()
        .bankEntrance(when: contentReady, delay: 0.52)
    }
  }

  @ViewBuilder private var homeOperations: some View {
    HStack {
      Text("Последние операции").font(.headline)
      Spacer()
      NavigationLink {
        HistoryView(bank: bank).pushedScreen()
      } label: {
        Text("Все операции")
      }
    }
    ForEach(bank.history.prefix(max(1, min(5, recentCount)))) { op in
      OperationRow(op: op, profile: bank.profile).depthScroll()
    }
  }

  private var homeHeader: some View {
    HStack(spacing: 8) {
      Button { tab = .profile } label: {
        HStack(spacing: 10) {
          profileAvatar
          VStack(alignment: .leading, spacing: 3) {
            Text("KNFinance").font(.headline.weight(.bold)).tracking(-0.35)
            Text(bank.profile.name).font(.subheadline).foregroundStyle(Ink.secondary)
          }
          .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(minHeight: 44)
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain)
      .accessibilityLabel("Профиль")
      .accessibilityIdentifier("header.profile")
      Spacer(minLength: 0)
      // Та же настройка, что «Профиль → Оформление и жесты».
      ThemeSlider(isDark: (theme.scheme ?? colorScheme) == .dark) { dark in
        ThemeFade.run { theme = dark ? .dark : .light }
      }
      NavigationLink {
        AccountUpdates(bank: bank).bankEntrance().pushedScreen()
      } label: {
        headerIcon("bell")
      }.accessibilityLabel("Уведомления")
      NavigationLink {
        HistoryView(bank: bank, searchOnly: true).pushedScreen()
      } label: {
        headerIcon("magnifyingglass")
      }.accessibilityLabel("Поиск операций").accessibilityIdentifier("header.search")
    }
  }

  private var profileAvatar: some View {
    avatar(size: 44)
  }

  private func avatar(size: CGFloat) -> some View {
    Text(String(bank.profile.name.prefix(1)))
      .font(.system(size: size * 0.39, weight: .semibold, design: .rounded))
      .foregroundStyle(Ink.redText)
      .frame(width: size, height: size)
      .background(
        LinearGradient(colors: [Ink.red.opacity(0.19), Ink.red.opacity(0.05)],
                       startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
      .overlay { Circle().strokeBorder(Ink.red.opacity(0.20)) }
      .accessibilityHidden(true)
  }

  private func headerIcon(_ symbol: String) -> some View {
    Image(systemName: symbol).font(.system(size: 17, weight: .medium))
      .frame(width: 44, height: 44)
      .background(Ink.surface, in: Circle())
      .overlay(Circle().strokeBorder(Ink.hairline, lineWidth: 0.5))
  }

  private var demoCardBalance: Int64 { bank.cardBalance(card) }

  private var cardAccount: some View {
    HStack(spacing: 10) {
      Circle().fill(card.glow(in: theme.scheme ?? colorScheme, locked: bank.isLocked(card)))
        .frame(width: 7, height: 7).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(card.name).font(.subheadline.weight(.semibold))
          .contentTransition(.opacity)
        // Раньше было "Демо-баланс карты" — в видео выглядело как несходящаяся сумма.
        Text("Баланс карты").font(.caption2).foregroundStyle(Ink.secondary)
      }
      Spacer(minLength: 6)
      Text(hideBalance ? "••••••" : bank.remote && !bank.hasSnapshot ? "—" : money(demoCardBalance))
        .font(.subheadline.weight(.semibold)).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.7)
        .contentTransition(reduce || hideBalance ? .identity : .numericText(value: Double(demoCardBalance)))
        .accessibilityIdentifier("cardBalance")
    }
    .padding(.horizontal, 14).padding(.vertical, 9)
    .background(.thinMaterial, in: .rect(cornerRadius: Radius.small))
    .animation(reduce ? nil : .easeInOut(duration: 0.28), value: card)
    .animation(reduce || hideBalance ? nil : .easeInOut(duration: 0.28), value: demoCardBalance)
    .transaction { if hideBalance { $0.animation = nil } }
  }

  private var balanceHeader: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack {
        Text("Доступный баланс").font(.subheadline.weight(.medium)).foregroundStyle(Ink.secondary)
        Spacer()
        Button { hideBalance.toggle() } label: {
          Image(systemName: hideBalance ? "eye.slash" : "eye")
            .font(.system(size: 16, weight: .semibold))
            .contentTransition(reduce ? .identity : .symbolEffect(.replace))
            .animation(reduce ? nil : .easeOut(duration: 0.18), value: hideBalance)
            .frame(width: 44, height: 44)
            .background(.primary.opacity(0.06), in: Circle().inset(by: 5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(hideBalance ? "Показать баланс" : "Скрыть баланс")
        .accessibilityIdentifier("home.eye")
      }
      Group {
        if hideBalance || (bank.remote && !bank.hasSnapshot) {
          Text(hideBalance ? "••••••" : "—")
        } else {
          // Баланс «накручивается» от 0 до реального значения после интро.
          CountingMoney(value: reduce ? Double(bank.balance) : counted)
        }
      }
      .font(.system(.largeTitle, design: .rounded, weight: .bold))
      .monospacedDigit().lineLimit(1).minimumScaleFactor(0.62)
      .accessibilityIdentifier("balance")
      .onChange(of: contentReady) {
        if contentReady {
          withAnimation(.easeOut(duration: 0.8)) { counted = Double(bank.balance) }
        }
      }
      .onChange(of: bank.balance) {
        if contentReady {
          withAnimation(.easeOut(duration: 0.4)) { counted = Double(bank.balance) }
        }
      }
    }
    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 13)
    .background {
      let shape = RoundedRectangle(cornerRadius: Radius.panel)
      shape.fill(Ink.surface.opacity(colorScheme == .dark ? 0.61 : 0.65))
        .overlay {
          shape.strokeBorder(
            LinearGradient(colors: [Ink.red.opacity(0.22), .primary.opacity(0.08), .clear],
                           startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }
  }

  private var accountOverview: some View {
    VStack(alignment: .leading, spacing: 20) {
      balanceHeader.bankEntrance(when: contentReady, delay: 0.12)
      CardCarousel(bank: bank, page: $page) { showingCard = true }
        .padding(.horizontal, -Space.screen)
        .background {
          if card == .premium {
            CardBackdrop(kind: card, locked: bank.isLocked(card))
          }
        }.bankEntrance(when: contentReady, delay: 0.24)
      cardAccount.bankEntrance(when: contentReady, delay: 0.32)
      if bank.isLocked(card) { Label("Карта заблокирована", systemImage: "lock.fill") }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 8) { quickActions }
        VStack(spacing: 8) { quickActions }
      }.buttonStyle(Depth3DStyle()).bankEntrance(when: contentReady, delay: 0.42)
    }
    .background {
      if card != .premium {
        // Extend the card's existing backdrop behind the balance without changing the layout.
        CardBackdrop(kind: card, locked: bank.isLocked(card))
          .id(card).transition(.opacity)
          .padding(.horizontal, -Space.screen)
          .padding(.top, -54)
      }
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
    .sensoryFeedback(.impact(weight: .medium), trigger: transfer) { _, new in new }
    NavigationLink {
      ReceiveQR(profile: bank.profile).bankEntrance().pushedScreen()
    } label: {
      quickLabel("Получить", "arrow.down.left")
    }
    Button {
      tab = .transfers
    } label: {
      quickLabel("Платежи", "square.grid.2x2")
    }
  }

  private func quickLabel(_ title: String, _ icon: String, primary: Bool = false) -> some View {
    VStack(spacing: 8) {
      Image(systemName: icon).font(.system(size: 17, weight: .semibold)).frame(height: 22)
      Text(title).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.7)
    }
    .padding(10).frame(maxWidth: .infinity, minHeight: 78)
    .foregroundStyle(primary ? Color.white : Color.primary)
    .background {
      let shape = RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
      if primary {
        shape.fill(Ink.action)
          .overlay(shape.strokeBorder(.white.opacity(0.18), lineWidth: 0.5))
          .shadow(color: Ink.red.opacity(0.18), radius: 8, y: 4)
      } else {
        shape.fill(Ink.surface).overlay(shape.strokeBorder(Ink.hairline, lineWidth: 0.5))
      }
    }
  }

  /// Что закрывает приложение: экран блокировки (после заставки) или заслонка вне активного состояния.
  private var coverKind: SecurityCover.Kind {
    if lock.isLocked { return introFinished ? .lock : .none }
    if phase != .active { return .shield }
    guard let request = lock.request else { return .none }
    return .confirm(request.id)
  }

  private func updateCover() {
    let kind = coverKind
    cover.show(kind, style: theme.interfaceStyle) {
      switch kind {
      case .none: EmptyView()
      case .shield: PrivacyShield()
      case .confirm:
        PINPrompt(lock: lock, reason: lock.request?.reason ?? "")
          .tint(.primary).environment(\.locale, Locale(identifier: "ru_RU"))
      case .lock:
        LockScreenHost(cover: cover, lock: lock, name: bank.profile.name) {
          // Даём закрыться экрану восстановления, затем предлагаем новый PIN.
          Task {
            try? await Task.sleep(for: .milliseconds(600))
            newPIN = true
          }
        }
      }
    }
  }

  /// До согласия с документами приложение не обращается к сети за курсами.
  private var needsConsent: Bool {
    let testing = isUITesting && ProcessInfo.processInfo.environment["KN_UI_CONSENT"] == nil
    return !testing && !LegalConsent.isGiven(in: bank.defaults)
  }

  private var consentHost: some View {
    Color.clear.sheet(isPresented: $askingConsent, onDismiss: offerProtection) {
      ConsentView {
        LegalConsent.give(in: bank.defaults)
        askingConsent = false
        Task { await RatesStore.shared.refresh() }
      }
    }
  }

  /// Один раз предлагает PIN-код.
  private func offerProtection() {
    guard !needsConsent, !lock.isEnabled, !isUITesting,
      !bank.defaults.bool(forKey: "security.offered")
    else { return }
    bank.defaults.set(true, forKey: "security.offered")
    offerPIN = true
  }

  /// «Удалить мои данные»: приложение возвращается к первому запуску.
  private func eraseData() {
    guard bank.pending == nil, !bank.sending else { return }
    // Сначала защита: она записывает свои настройки, их сотрёт следующий шаг.
    lock.reset()
    bank.eraseAll(alsoFrom: [.standard])
    servicesPath = []
    page = 0
    tab = .home
    Task {
      // Даём закрыться странице, затем снова показываем документы.
      try? await Task.sleep(for: .milliseconds(600))
      askingConsent = needsConsent
    }
  }

  private func flipCard() {
    backVisible.toggle()
  }

  private var cardDetails: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        CardCarousel(bank: bank, page: $page, backVisible: backVisible, revealDetails: revealDetails, open: flipCard)
          .background {
            CardBackdrop(kind: card, locked: bank.isLocked(card))
              .id(card).transition(.opacity)
          }
        Button(action: flipCard) {
          Label(
            backVisible ? "Показать лицевую сторону" : "Перевернуть карту",
            systemImage: "arrow.triangle.2.circlepath")
        }.buttonStyle(.bordered).frame(maxWidth: .infinity)
          .onChange(of: page) { backVisible = false; revealDetails = false }
          .onChange(of: phase) { if phase != .active { revealDetails = false } }
          .onDisappear { backVisible = false; revealDetails = false }
        VStack(alignment: .leading, spacing: 14) {
          HStack {
            Text("Реквизиты карты").font(.headline)
            Spacer()
            Button {
              if revealDetails {
                revealDetails = false
              } else {
                Task { if await lock.confirm(reason: "Показать реквизиты карты") { revealDetails = true } }
              }
            } label: {
              Image(systemName: revealDetails ? "eye.slash" : "eye")
                .contentTransition(reduce ? .identity : .symbolEffect(.replace))
                .animation(reduce ? nil : .easeOut(duration: 0.22), value: revealDetails)
                .frame(width: 44, height: 44).background(.thinMaterial, in: Circle())
            }.accessibilityLabel(revealDetails ? "Скрыть реквизиты" : "Показать реквизиты")
          }
          VStack(alignment: .leading, spacing: 9) {
            Text("Номер карты").font(.caption).foregroundStyle(Ink.secondary)
            Text(revealDetails ? card.demoNumber(bank.profile) : "••••  ••••  ••••  " + card.digits(bank.profile))
              .font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
            Divider()
            Text("Владелец").font(.caption).foregroundStyle(Ink.secondary)
            Text(revealDetails ? bank.profile.cardholder : "••••  •••••••").font(.subheadline.weight(.medium))
          }.padding(14).background(Ink.background, in: .rect(cornerRadius: Radius.small))
            .overlay { RoundedRectangle(cornerRadius: Radius.small).strokeBorder(.primary.opacity(0.10)) }
          Label(bank.isLocked(card) ? "Карта заблокирована" : "Карта активна",
                systemImage: bank.isLocked(card) ? "lock.fill" : "lock.open").font(.subheadline)
          Button(bank.isLocked(card) ? "Разблокировать карту" : "Заблокировать карту") {
            withAnimation(reduce ? nil : .easeInOut(duration: 0.28)) { bank.toggleCard(card) }
          }.buttonStyle(.bordered)
        }.padding().frame(maxWidth: .infinity, alignment: .leading)
            .card(Radius.card).padding(.horizontal)
          .bankEntrance(delay: 0.08)
        Text("Блокировка действует на карточные операции. Переводы со счёта остаются доступны.")
          .font(.footnote).foregroundStyle(Ink.secondary).padding(.horizontal)
        Text("Управление картой").font(.headline).padding(.horizontal).padding(.top, 6)
        CardControls(bank: bank, card: card).padding(.horizontal).bankEntrance(delay: 0.14)
      }.padding(.vertical)
    }
    // Запас снизу, чтобы настройки карты не прятались под док.
    .contentMargins(.bottom, 90, for: .scrollContent)
    .background(Ink.background).navigationTitle("Карта")
  }

  private var bottomBar: some View {
    BankNavigationBar(selection: $tab) { scanner = true }
      // Плавное затемнение под доком: контент не просвечивает в вырезе вокруг кнопки QR.
      .background(alignment: .bottom) {
        LinearGradient(
          colors: [Ink.background.opacity(0), Ink.background],
          startPoint: .top, endPoint: .center
        )
        .frame(height: 130)
        .ignoresSafeArea(edges: .bottom)
        .allowsHitTesting(false)
      }
      .transition(.move(edge: .bottom).combined(with: .opacity))
  }

  var body: some View {
    VStack(spacing: 0) {
      TabView(selection: $tab) {
        NavigationStack {
          home
            .dockRoot { tab == .home }
            .navigationDestination(isPresented: $showingCard) { cardDetails.pushedScreen() }
        }
          .environment(\.bankOffscreen, tab != .home)
          .toolbar(.hidden, for: .tabBar).tabItem { Label("Главная", systemImage: "house") }.tag(
            BankTab.home)
        NavigationStack {
          TransferHub(
            bank: bank, send: { transfer = true }, scan: { scanner = true },
            authorize: { await lock.confirm(reason: $0) })
            .dockRoot { tab == .transfers }
        }.toolbar(.hidden, for: .tabBar).tabItem {
          Label("Платежи", systemImage: "arrow.left.arrow.right")
        }.tag(BankTab.transfers)
        NavigationStack { HistoryView(bank: bank).dockRoot { tab == .history } }
          .toolbar(.hidden, for: .tabBar).tabItem {
            Label("История", systemImage: "clock.arrow.circlepath")
          }.tag(BankTab.history)
        NavigationStack {
          ProfileView(bank: bank, lock: lock, theme: $theme,
                      openSettings: { settings = true }, erase: eraseData, back: { tab = .home })
        }
          .toolbar(.hidden, for: .tabBar)
          .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
          .tag(BankTab.profile)
        Services(
          bank: bank, path: $servicesPath, scan: { scanner = true },
          isCurrent: { tab == .more }
        )
        .toolbar(.hidden, for: .tabBar).tabItem { Label("Ещё", systemImage: "ellipsis.circle") }
        .tag(
          BankTab.more)
      }
      .environment(dock)
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
      VStack(spacing: 0) { if !dockHidden { bottomBar } }
        .animation(reduce ? nil : .snappy(duration: 0.25), value: dockHidden)
    }
    // Пока приложение заблокировано, содержимое недоступно и для VoiceOver.
    .accessibilityHidden(lock.isLocked)
    // Подложка под заставкой. Сам экран блокировки живёт в отдельном окне, см. SecurityCover.
    .overlay { if lock.isLocked { Ink.background.ignoresSafeArea() } }
    .overlay {
      if !reduce && !introFinished {
        ZStack {
          Ink.background.ignoresSafeArea()
          VStack(spacing: 16) {
            ZStack {
              Circle().fill(Ink.red.opacity(0.17)).blur(radius: 23).padding(12)
              ZStack {
                LinearGradient(colors: [Color(red: 0.76, green: 0.015, blue: 0.16), Ink.red,
                                        Color(red: 1, green: 0.56, blue: 0.61)],
                               startPoint: .bottomLeading, endPoint: .topTrailing)
                LinearGradient(colors: [.clear, .white.opacity(0.96), .clear],
                               startPoint: .leading, endPoint: .trailing)
                  .frame(width: 48, height: 196)
                  .rotationEffect(.degrees(24))
                  .offset(x: introGlint ? 116 : -116)
              }
              .frame(width: 138, height: 138)
              .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
              .mask(MonogramReveal(progress: introProgress).blur(radius: 1.5))
              .clipShape(Circle())
            }.frame(width: 138, height: 138)
            VStack(spacing: 6) {
              Text("KNFinance").font(.title2.weight(.semibold)).tracking(1.6)
              AuthorLine()
            }
            .opacity(max(0, min(1, (introProgress - 0.74) * 5)))
          }
        }
        .transition(.opacity)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      }
    }
    .onChange(of: tab) {
      if !introFinished { withAnimation(.easeOut(duration: 0.18)) { introFinished = true } }
    }
    .task(id: reduce) {
      guard !introFinished else { return }
      guard !reduce else { introFinished = true; return }
      withAnimation(.linear(duration: 0.55)) { introProgress = 1 }
      #if DEBUG
        // Для скриншотов: заставка остаётся на экране с полностью нарисованным логотипом.
        if ProcessInfo.processInfo.environment["KN_INTRO_HOLD"] != nil { return }
      #endif
      do {
        try await Task.sleep(for: .milliseconds(250))
        withAnimation(.easeInOut(duration: 0.35)) { introGlint = true }
        // Чуть дольше, чем нужно логотипу: подпись автора должна успеть прочитаться.
        try await Task.sleep(for: .milliseconds(850))
      } catch { return }
      withAnimation(.easeOut(duration: 0.2)) { introFinished = true }
    }
    .onChange(of: introFinished) {
      guard introFinished else { return }
      if needsConsent { askingConsent = true } else { offerProtection() }
    }
    .background { consentHost }
    .sheet(isPresented: $offerPIN) { PINSetup(lock: lock, onboarding: true) }
    .sheet(isPresented: $newPIN) { PINSetup(lock: lock) }
    .sheet(item: $paymentDraft) { draft in
      PaymentForm(bank: bank, draft: draft, authorize: { await lock.confirm(reason: $0) })
    }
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
      item: Binding(
        get: {
          transfer || scanner || settings || qrDraft != nil ? nil : bank.recovered
        },
        set: { bank.recovered = $0 }
      )
    ) { op in
      NavigationStack {
        ScrollView { Receipt(op: op, profile: bank.profile).padding().bankEntrance() }
          .navigationTitle("Квитанция")
          .navigationBarTitleDisplayMode(.inline)
          .toolbar {
            ToolbarItem(placement: .cancellationAction) {
              BankBackButton(title: "Закрыть") { bank.recovered = nil }
            }
          }
      }.presentationDragIndicator(.visible)
    }
    .sheet(isPresented: $transfer, onDismiss: { qrDraft = nil }) {
      TransferView(bank: bank, qr: qrDraft, authorize: { await lock.confirm(reason: $0) })
    }
    .task(id: "\(bank.address)/\(bank.profile.rawValue)/\(bank.remote)/\(phase)") {
      guard phase == .active, bank.remote else { return }
      // Без связи с сервером опрашиваем всё реже (2 → 30 с), чтобы не тратить батарею и не засорять консоль.
      var delay = 2.0
      while !Task.isCancelled {
        await bank.refresh()
        delay = bank.problem == nil ? 2 : min(30, delay * 2)
        do { try await Task.sleep(for: .seconds(delay)) } catch { return }
      }
    }.sensoryFeedback(.success, trigger: bank.feedback)
    .onChange(of: introFinished) { updateCover() }
    .onChange(of: lock.request?.id) { updateCover() }
    .onChange(of: phase) {
      if phase != .inactive { cover.isForeground = phase == .active }
      // Сначала блокировка, потом окно: иначе при возврате на миг открылось бы содержимое.
      lock.scenePhaseChanged(to: phase)
      updateCover()
      if phase == .active, !needsConsent { Task { await RatesStore.shared.refresh() } }
    }
    .task {
      // Фишка: встряхните телефон (в симуляторе Device → Shake), чтобы скрыть или показать баланс.
      for await _ in NotificationCenter.default.notifications(named: .deviceShaken) {
        guard shakeToHide, !lock.isLocked else { continue }
        withAnimation(reduce ? nil : .snappy(duration: 0.25)) { hideBalance.toggle() }
        bank.feedback += 1
      }
    }
    .onChange(of: lock.isLocked) {
      updateCover()
      if lock.isLocked {
        transfer = false; scanner = false; settings = false; revealDetails = false; paymentDraft = nil
      }
    }
    .environment(\.hidesAmounts, hideBalance)
    .preferredColorScheme(theme.scheme).tint(.primary).environment(
      \.locale, Locale(identifier: "ru_RU"))
  }

}

/// Текст с суммой, который плавно «крутит» цифры при изменении значения.
private struct CountingMoney: View, Animatable {
  var value: Double
  var animatableData: Double {
    get { value }
    set { value = newValue }
  }
  var body: some View { Text(money(Int64(value))) }
}

private struct MonogramReveal: Shape {
  var progress: CGFloat
  var animatableData: CGFloat {
    get { progress }
    set { progress = newValue }
  }

  func path(in rect: CGRect) -> Path {
    func phase(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
      min(1, max(0, (progress - start) / (end - start)))
    }
    let rim = Circle().inset(by: rect.width * 0.025)
      .trim(from: 0, to: phase(0, 0.48))
      .rotation(.degrees(45))
      .path(in: rect)
      .strokedPath(StrokeStyle(lineWidth: rect.width * 0.058, lineCap: .round))
    var reveal = rim
    let bands: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
      (0.17, 0.29, 0.19, 0.48),
      (0.29, 0.58, 0.38, 0.69),
      (0.58, 0.86, 0.59, 0.90),
    ]
    for (left, right, start, end) in bands {
      // Скруглённые полосы: буквы проявляются мягко, без острых углов.
      let height = rect.height * 0.70 * phase(start, end)
      guard height > 0 else { continue }
      let band = CGRect(x: rect.width * left, y: rect.height * 0.15,
                        width: rect.width * (right - left), height: height)
      let radius = min(band.width * 0.25, band.height / 2)
      reveal.addPath(Path(roundedRect: band, cornerRadius: radius, style: .continuous))
    }
    return reveal
  }
}

