////
////  ContentView.swift
////  KNFinance
////
////  Created by Komron Nazarov on 29/11/26.
////
//
//import SwiftUI
//
//struct ContentView: View {
//  @State private var bank: Bank
//  init() {
//    #if DEBUG
//      let suite = ProcessInfo.processInfo.environment["KN_UI_SUITE"].flatMap(
//        UserDefaults.init(suiteName:))
//      _bank = State(initialValue: Bank(defaults: suite ?? .standard))
//      _hideBalance = AppStorage(wrappedValue: false, "home.hideBalance", store: suite ?? .standard)
//    #else
//      _bank = State(initialValue: Bank())
//    #endif
//  }
//  @Environment(\.scenePhase) private var phase
//  @Environment(\.colorScheme) private var colorScheme
//  @State private var qrDraft: PaymentQR?
//  @State private var scanner = false
//  @State private var servicesPath: [ServicePage] = []
//  @Environment(\.accessibilityReduceMotion) private var reduce
//  @AppStorage("home.recentCount") private var recentCount = 3
//  @State private var settings = false
//  @State private var transfer = false
//  @State private var tab = BankTab.home
//  @AppStorage("appearance.theme") private var theme = AppTheme.system
//  @State private var showingCard = false
//  @State private var introFinished = false
//  @State private var introProgress: CGFloat = 0
//  @State private var introGlint = false
//  @State private var backVisible = false
//  @State private var revealDetails = false
//  @State private var page = 0
//  private var card: CardKind { .at(page) }
//
//  private var accountContext: String {
//    bank.profile.rawValue + (bank.remote ? "@" + bank.address : "@local")
//  }
//
//  @AppStorage("home.hideBalance") private var hideBalance = false
//
//  private var home: some View {
//    ScrollView {
//      VStack(alignment: .leading, spacing: 20) {
//        homeHeader.bankEntrance(when: introFinished)
//        accountOverview
//        if bank.pending != nil { Label("Ожидаем подтверждения сервера", systemImage: "clock") }
//        if let problem = bank.problem { Label(problem, systemImage: "exclamationmark.triangle") }
//        GoalCard(profile: bank.profile, defaults: bank.defaults).id(bank.profile)
//          .bankEntrance(when: introFinished, delay: 0.18)
//        HStack {
//          Text("Последние операции").font(.headline)
//          Spacer()
//          NavigationLink("Все операции") { HistoryView(bank: bank) }
//        }
//        ForEach(bank.history.prefix(max(1, min(5, recentCount)))) { op in
//          OperationRow(op: op, profile: bank.profile)
//        }
//      }.padding(22)
//    }.background(Ink.background).foregroundStyle(Color.primary)
//  }
//
//  private var homeHeader: some View {
//    HStack(spacing: 8) {
//      Button { tab = .profile } label: {
//        HStack(spacing: 10) {
//          profileAvatar
//          VStack(alignment: .leading, spacing: 3) {
//            Text("KNFinance").font(.headline.weight(.bold)).tracking(-0.35)
//            Text(bank.profile.name).font(.subheadline).foregroundStyle(.secondary)
//          }
//          .lineLimit(1).minimumScaleFactor(0.75)
//        }
//        .frame(minHeight: 44)
//        .contentShape(Rectangle())
//      }
//      .buttonStyle(.plain)
//      .accessibilityLabel("Профиль")
//      .accessibilityIdentifier("header.profile")
//      Spacer(minLength: 0)
//      NavigationLink {
//        AccountUpdates(bank: bank).bankEntrance()
//      } label: {
//        headerIcon("bell")
//      }.accessibilityLabel("Уведомления")
//      NavigationLink {
//        HistoryView(bank: bank, searchOnly: true)
//      } label: {
//        headerIcon("magnifyingglass")
//      }.accessibilityLabel("Поиск операций").accessibilityIdentifier("header.search")
//    }
//  }
//
//  private var profileAvatar: some View {
//    avatar(size: 44)
//  }
//
//  private func avatar(size: CGFloat) -> some View {
//    Text(String(bank.profile.name.prefix(1)))
//      .font(.system(size: size * 0.39, weight: .semibold, design: .rounded))
//      .foregroundStyle(Ink.red)
//      .frame(width: size, height: size)
//      .background(
//        LinearGradient(colors: [Ink.red.opacity(0.19), Ink.red.opacity(0.05)],
//                       startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
//      .overlay { Circle().strokeBorder(Ink.red.opacity(0.20)) }
//      .accessibilityHidden(true)
//  }
//
//  private func headerIcon(_ symbol: String) -> some View {
//    Image(systemName: symbol).font(.system(size: 17, weight: .medium))
//      .frame(width: 44, height: 44)
//      .background(Ink.surface, in: Circle())
//  }
//
//  private var demoCardBalance: Int64 {
//    let balance = bank.balance
//    let wallet = balance / 5
//    let premium = balance / 4
//    switch card {
//    case .wallet: return wallet
//    case .physical: return balance - wallet - premium
//    case .premium: return premium
//    }
//  }
//
//  private var cardAccount: some View {
//    HStack(spacing: 10) {
//      Circle().fill(card.glow(in: theme.scheme ?? colorScheme, locked: bank.isLocked(card)))
//        .frame(width: 7, height: 7).accessibilityHidden(true)
//      VStack(alignment: .leading, spacing: 2) {
//        Text(card.name).font(.subheadline.weight(.semibold))
//          .contentTransition(.opacity)
//        Text("Демо-баланс карты").font(.caption2).foregroundStyle(.secondary)
//      }
//      Spacer(minLength: 6)
//      Text(hideBalance ? "••••••" : bank.remote && !bank.hasSnapshot ? "—" : money(demoCardBalance))
//        .font(.subheadline.weight(.semibold)).monospacedDigit()
//        .lineLimit(1).minimumScaleFactor(0.7)
//        .contentTransition(reduce || hideBalance ? .identity : .numericText(value: Double(demoCardBalance)))
//        .accessibilityIdentifier("cardBalance")
//    }
//    .padding(.horizontal, 14).padding(.vertical, 9)
//    .background(.thinMaterial, in: .rect(cornerRadius: 14))
//    .animation(reduce ? nil : .easeInOut(duration: 0.28), value: card)
//    .animation(reduce || hideBalance ? nil : .easeInOut(duration: 0.28), value: demoCardBalance)
//    .transaction { if hideBalance { $0.animation = nil } }
//  }
//
//  private var balanceHeader: some View {
//    VStack(alignment: .leading, spacing: 2) {
//      HStack {
//        Text("Доступный баланс").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
//        Spacer()
//        Button { hideBalance.toggle() } label: {
//          Image(systemName: hideBalance ? "eye.slash" : "eye")
//            .font(.system(size: 16, weight: .semibold))
//            .contentTransition(reduce ? .identity : .symbolEffect(.replace))
//            .animation(reduce ? nil : .easeOut(duration: 0.18), value: hideBalance)
//            .frame(width: 44, height: 44)
//            .background(.primary.opacity(0.06), in: Circle().inset(by: 5))
//        }
//        .buttonStyle(.plain)
//        .accessibilityLabel(hideBalance ? "Показать баланс" : "Скрыть баланс")
//        .accessibilityIdentifier("home.eye")
//      }
//      Text(hideBalance ? "••••••" : bank.remote && !bank.hasSnapshot ? "—" : money(bank.balance))
//        .font(.system(.largeTitle, design: .rounded, weight: .bold))
//        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.62)
//        .accessibilityIdentifier("balance")
//        .contentTransition(reduce || hideBalance ? .identity : .numericText(value: Double(bank.balance)))
//        .animation(reduce || hideBalance ? nil : .easeOut(duration: 0.32), value: bank.balance)
//    }
//    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 13)
//    .background {
//      let shape = RoundedRectangle(cornerRadius: 20)
//      shape.fill(Ink.surface.opacity(colorScheme == .dark ? 0.61 : 0.65))
//        .overlay {
//          shape.strokeBorder(
//            LinearGradient(colors: [Ink.red.opacity(0.22), .primary.opacity(0.08), .clear],
//                           startPoint: .topLeading, endPoint: .bottomTrailing))
//        }
//    }
//  }
//
//  private var accountOverview: some View {
//    VStack(alignment: .leading, spacing: 20) {
//      balanceHeader.bankEntrance(when: introFinished, delay: 0.04)
//      CardCarousel(bank: bank, page: $page) { showingCard = true }
//        .padding(.horizontal, -22)
//        .background {
//          if card == .premium {
//            CardBackdrop(kind: card, locked: bank.isLocked(card))
//          }
//        }.bankEntrance(when: introFinished, delay: 0.09)
//      cardAccount.bankEntrance(when: introFinished, delay: 0.12)
//      if bank.isLocked(card) { Label("Карта заблокирована", systemImage: "lock.fill") }
//      ViewThatFits(in: .horizontal) {
//        HStack(spacing: 8) { quickActions }
//        VStack(spacing: 8) { quickActions }
//      }.bankEntrance(when: introFinished, delay: 0.14)
//    }
//    .background {
//      if card != .premium {
//        // Extend the card's existing backdrop behind the balance without changing the layout.
//        CardBackdrop(kind: card, locked: bank.isLocked(card))
//          .id(card).transition(.opacity)
//          .padding(.horizontal, -22)
//          .padding(.top, -54)
//      }
//    }
//  }
//
//  @ViewBuilder private var quickActions: some View {
//    Button {
//      transfer = true
//    } label: {
//      quickLabel("Перевести", "arrow.up.right", primary: true)
//    }
//    .accessibilityIdentifier("transfer").disabled(
//      !bank.ready || bank.pending != nil || bank.sending)
//    NavigationLink {
//      ReceiveQR(profile: bank.profile).bankEntrance()
//    } label: {
//      quickLabel("Получить", "arrow.down.left")
//    }
//    Button {
//      scanner = true
//    } label: {
//      quickLabel("По QR", "qrcode.viewfinder")
//    }
//  }
//
//  private func quickLabel(_ title: String, _ icon: String, primary: Bool = false) -> some View {
//    VStack(spacing: 6) {
//      Image(systemName: icon).font(.headline)
//      Text(title).font(.subheadline.weight(.semibold)).fixedSize(horizontal: true, vertical: false)
//    }.padding(10).frame(maxWidth: .infinity)
//      .foregroundStyle(primary ? Color.white : Color.primary)
//      .background(primary ? Ink.red : Ink.surface, in: .rect(cornerRadius: 14))
//  }
//
//  private func flipCard() {
//    backVisible.toggle()
//  }
//
//  private var cardDetails: some View {
//    ScrollView {
//      VStack(alignment: .leading, spacing: 18) {
//        CardCarousel(bank: bank, page: $page, backVisible: backVisible, revealDetails: revealDetails, open: flipCard)
//          .background {
//            CardBackdrop(kind: card, locked: bank.isLocked(card))
//              .id(card).transition(.opacity)
//          }
//        Button(action: flipCard) {
//          Label(
//            backVisible ? "Показать лицевую сторону" : "Перевернуть карту",
//            systemImage: "arrow.triangle.2.circlepath")
//        }.buttonStyle(.bordered).frame(maxWidth: .infinity)
//          .onChange(of: page) { backVisible = false; revealDetails = false }
//          .onChange(of: phase) { if phase != .active { revealDetails = false } }
//          .onDisappear { backVisible = false; revealDetails = false }
//        VStack(alignment: .leading, spacing: 14) {
//          HStack {
//            Text("Реквизиты карты").font(.headline)
//            Spacer()
//            Button { revealDetails.toggle() } label: {
//              Image(systemName: revealDetails ? "eye.slash" : "eye")
//                .contentTransition(reduce ? .identity : .symbolEffect(.replace))
//                .animation(reduce ? nil : .easeOut(duration: 0.22), value: revealDetails)
//                .frame(width: 44, height: 44).background(.thinMaterial, in: Circle())
//            }.accessibilityLabel(revealDetails ? "Скрыть реквизиты" : "Показать реквизиты")
//          }
//          VStack(alignment: .leading, spacing: 9) {
//            Text("Номер карты").font(.caption).foregroundStyle(.secondary)
//            Text(revealDetails ? card.demoNumber(bank.profile) : "••••  ••••  ••••  " + card.digits(bank.profile))
//              .font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
//            Divider()
//            Text("Владелец").font(.caption).foregroundStyle(.secondary)
//            Text(revealDetails ? bank.profile.cardholder : "••••  •••••••").font(.subheadline.weight(.medium))
//          }.padding(14).background(Ink.background, in: .rect(cornerRadius: 12))
//            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.10)) }
//          Label(bank.isLocked(card) ? "Карта заблокирована" : "Карта активна",
//                systemImage: bank.isLocked(card) ? "lock.fill" : "lock.open").font(.subheadline)
//          Button(bank.isLocked(card) ? "Разблокировать карту" : "Заблокировать карту") {
//            withAnimation(reduce ? nil : .easeInOut(duration: 0.28)) { bank.toggleCard(card) }
//          }.buttonStyle(.bordered)
//        }.padding().frame(maxWidth: .infinity, alignment: .leading)
//            .background(Ink.surface, in: .rect(cornerRadius: 18)).padding(.horizontal)
//          .bankEntrance(delay: 0.08)
//        Text("Блокировка действует на карточные операции. Переводы со счёта остаются доступны.")
//          .font(.footnote).foregroundStyle(.secondary).padding(.horizontal)
//      }.padding(.vertical)
//    }.background(Ink.background).navigationTitle("Карта")
//  }
//
//  private var profileScreen: some View {
//    ScrollView {
//      VStack(alignment: .leading, spacing: 20) {
//        profileHero.bankEntrance()
//
//        HStack(spacing: 10) {
//          NavigationLink {
//            ReceiveQR(profile: bank.profile).bankEntrance()
//          } label: {
//            profileShortcut("Мой QR", "qrcode")
//          }
//          NavigationLink {
//            BankHelp().bankEntrance()
//          } label: {
//            profileShortcut("Помощь", "questionmark.bubble")
//          }
//        }.bankEntrance(delay: 0.05)
//
//        VStack(alignment: .leading, spacing: 8) {
//          Text("Аккаунт").font(.headline)
//          VStack(spacing: 0) {
//            LabeledContent {
//              Text(bank.remote ? "Демо API" : "На устройстве").foregroundStyle(.secondary)
//            } label: {
//              Label("Режим", systemImage: bank.remote ? "network" : "iphone")
//            }.padding(14)
//            Divider().padding(.horizontal, 14)
//            Button { settings = true } label: {
//              profileLink("Демо-настройки", "slider.horizontal.3")
//            }
//          }.background(Ink.surface, in: .rect(cornerRadius: 17))
//        }.bankEntrance(delay: 0.06)
//
//        VStack(alignment: .leading, spacing: 8) {
//          Text("Приложение").font(.headline)
//          VStack(spacing: 0) {
//            HStack(spacing: 8) {
//              Label("Тема", systemImage: "circle.lefthalf.filled")
//              Spacer(minLength: 4)
//              Picker("Тема", selection: $theme) {
//                ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
//              }
//              .labelsHidden().pickerStyle(.menu).accessibilityIdentifier("theme")
//            }.padding(.horizontal, 14).frame(minHeight: 46)
//            Divider().padding(.horizontal, 14)
//            NavigationLink {
//              HomePreferences().bankEntrance()
//            } label: {
//              profileLink("Параметры главной", "slider.horizontal.3")
//            }
//            Divider().padding(.horizontal, 14)
//            NavigationLink {
//              AccountUpdates(bank: bank).bankEntrance()
//            } label: {
//              profileLink("Уведомления", "bell")
//            }
//            Divider().padding(.horizontal, 14)
//            NavigationLink {
//              JournalView().bankEntrance()
//            } label: {
//              profileLink("Личный журнал", "book")
//            }
//          }.background(Ink.surface, in: .rect(cornerRadius: 17))
//        }.bankEntrance(delay: 0.12)
//      }.padding(20)
//    }
//    .buttonStyle(.plain)
//    .background(Ink.background)
//    .navigationTitle("Профиль")
//    .navigationBarTitleDisplayMode(.inline)
//    .toolbar {
//      ToolbarItem(placement: .topBarLeading) {
//        BankBackButton(title: "Назад") { tab = .home }
//      }
//    }
//  }
//
//  private var profileHero: some View {
//    VStack(alignment: .leading, spacing: 16) {
//      avatar(size: 58)
//      VStack(alignment: .leading, spacing: 4) {
//        Text(bank.profile.name).font(.title.weight(.bold))
//        Text(bank.profile.cardholder).font(.caption.weight(.medium))
//          .tracking(1.2).foregroundStyle(.white.opacity(0.76))
//      }
//    }
//    .foregroundStyle(.white)
//    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
//    .background {
//      let shape = RoundedRectangle(cornerRadius: 24)
//      shape.fill(LinearGradient(
//        colors: [Color(red: 0.29, green: 0.04, blue: 0.10), Color(white: 0.07)],
//        startPoint: .topLeading, endPoint: .bottomTrailing))
//        .overlay {
//          CardBackdrop(kind: .physical, locked: false, isProfileHeader: true)
//            .environment(\.colorScheme, .dark)
//            .opacity(0.36)
//        }
//        .overlay(alignment: .trailing) {
//          Color.white.opacity(0.21)
//            .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
//            .frame(width: 108, height: 108).padding(.trailing, 14)
//            .accessibilityHidden(true)
//        }
//        .clipShape(shape)
//    }
//  }
//
//  private func profileShortcut(_ title: String, _ icon: String) -> some View {
//    VStack(alignment: .leading, spacing: 11) {
//      Image(systemName: icon).font(.system(size: 19, weight: .medium)).foregroundStyle(Ink.red)
//      Text(title).font(.subheadline.weight(.semibold))
//    }
//    .frame(maxWidth: .infinity, alignment: .leading)
//    .padding(14).background(Ink.surface, in: .rect(cornerRadius: 16))
//    .accessibilityElement(children: .combine)
//  }
//
//  private func profileLink(_ title: String, _ icon: String) -> some View {
//    HStack {
//      Label(title, systemImage: icon)
//      Spacer(minLength: 8)
//      Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
//    }.padding(14).contentShape(Rectangle())
//  }
//
//  var body: some View {
//    VStack(spacing: 0) {
//      TabView(selection: $tab) {
//        NavigationStack {
//          home
//            .navigationDestination(isPresented: $showingCard) { cardDetails }
//        }
//          .toolbar(.hidden, for: .tabBar).tabItem { Label("Главная", systemImage: "house") }.tag(
//            BankTab.home)
//        NavigationStack {
//          TransferHub(bank: bank, send: { transfer = true }, scan: { scanner = true })
//        }.toolbar(.hidden, for: .tabBar).tabItem {
//          Label("Переводы", systemImage: "arrow.left.arrow.right")
//        }.tag(BankTab.transfers)
//        NavigationStack { HistoryView(bank: bank) }
//          .toolbar(.hidden, for: .tabBar).tabItem {
//            Label("История", systemImage: "clock.arrow.circlepath")
//          }.tag(BankTab.history)
//        NavigationStack { profileScreen }
//          .toolbar(.hidden, for: .tabBar)
//          .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
//          .tag(BankTab.profile)
//        Services(
//          bank: bank, path: $servicesPath, theme: $theme, scan: { scanner = true },
//          configure: { settings = true }
//        )
//        .toolbar(.hidden, for: .tabBar).tabItem { Label("Ещё", systemImage: "ellipsis.circle") }
//        .tag(
//          BankTab.more)
//      }
//    }
//    .safeAreaInset(edge: .bottom, spacing: 0) {
//      BankNavigationBar(selection: $tab) { scanner = true }
//    }
//    .overlay {
//      if !reduce && !introFinished {
//        ZStack {
//          Ink.background.ignoresSafeArea()
//          VStack(spacing: 16) {
//            ZStack {
//              Circle().fill(Ink.red.opacity(0.17)).blur(radius: 23).padding(12)
//              ZStack {
//                LinearGradient(colors: [Color(red: 0.76, green: 0.015, blue: 0.16), Ink.red,
//                                        Color(red: 1, green: 0.56, blue: 0.61)],
//                               startPoint: .bottomLeading, endPoint: .topTrailing)
//                LinearGradient(colors: [.clear, .white.opacity(0.96), .clear],
//                               startPoint: .leading, endPoint: .trailing)
//                  .frame(width: 48, height: 196)
//                  .rotationEffect(.degrees(24))
//                  .offset(x: introGlint ? 116 : -116)
//              }
//              .frame(width: 138, height: 138)
//              .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
//              .mask(MonogramReveal(progress: introProgress))
//              .clipShape(Circle())
//            }.frame(width: 138, height: 138)
//            Text("KNFinance").font(.title2.weight(.semibold)).tracking(1.6)
//              .opacity(max(0, min(1, (introProgress - 0.74) * 5)))
//          }
//        }
//        .transition(.opacity)
//        .allowsHitTesting(false)
//        .accessibilityHidden(true)
//      }
//    }
//    .onChange(of: tab) {
//      if !introFinished { withAnimation(.easeOut(duration: 0.18)) { introFinished = true } }
//    }
//    .task(id: reduce) {
//      guard !introFinished else { return }
//      guard !reduce else { introFinished = true; return }
//      withAnimation(.linear(duration: 1.15)) { introProgress = 1 }
//      do {
//        try await Task.sleep(for: .milliseconds(760))
//        withAnimation(.easeInOut(duration: 0.78)) { introGlint = true }
//        try await Task.sleep(for: .milliseconds(1170))
//      } catch { return }
//      withAnimation(.easeOut(duration: 0.26)) { introFinished = true }
//    }
//    .sheet(isPresented: $scanner, onDismiss: { if qrDraft != nil { transfer = true } }) {
//      ScanQR(bank: bank) {
//        qrDraft = $0
//        scanner = false
//      }
//    }
//    .id(accountContext)
//    .alert(
//      "Перевод отклонён",
//      isPresented: Binding(
//        get: { bank.declined != nil }, set: { if !$0 { bank.declined = nil } })
//    ) {
//      Button("Закрыть") { bank.declined = nil }
//    } message: {
//      Text(bank.declined ?? "")
//    }
//    .sheet(isPresented: $settings) { DemoSettings(bank: bank) }
//    .sheet(
//      item: Binding(
//        get: {
//          transfer || scanner || settings || qrDraft != nil ? nil : bank.recovered
//        },
//        set: { bank.recovered = $0 }
//      )
//    ) { op in
//      NavigationStack {
//        ScrollView { Receipt(op: op, profile: bank.profile).padding().bankEntrance() }
//          .navigationTitle("Квитанция")
//          .navigationBarTitleDisplayMode(.inline)
//          .toolbar {
//            ToolbarItem(placement: .cancellationAction) {
//              BankBackButton(title: "Закрыть") { bank.recovered = nil }
//            }
//          }
//      }.presentationDragIndicator(.visible)
//    }
//    .sheet(isPresented: $transfer, onDismiss: { qrDraft = nil }) {
//      TransferView(bank: bank, qr: qrDraft)
//    }
//    .task(id: "\(bank.address)/\(bank.profile.rawValue)/\(bank.remote)/\(phase)") {
//      guard phase == .active, bank.remote else { return }
//      while !Task.isCancelled {
//        await bank.refresh()
//        do { try await Task.sleep(for: .seconds(2)) } catch { return }
//      }
//    }.sensoryFeedback(.success, trigger: bank.feedback)
//    .preferredColorScheme(theme.scheme).tint(.primary).environment(
//      \.locale, Locale(identifier: "ru_RU"))
//  }
//
//}
//
//private struct MonogramReveal: Shape {
//  var progress: CGFloat
//  var animatableData: CGFloat {
//    get { progress }
//    set { progress = newValue }
//  }
//
//  func path(in rect: CGRect) -> Path {
//    func phase(_ start: CGFloat, _ end: CGFloat) -> CGFloat {
//      min(1, max(0, (progress - start) / (end - start)))
//    }
//    let rim = Circle().inset(by: rect.width * 0.025)
//      .trim(from: 0, to: phase(0, 0.48))
//      .rotation(.degrees(45))
//      .path(in: rect)
//      .strokedPath(StrokeStyle(lineWidth: rect.width * 0.058))
//    var reveal = rim
//    let bands: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
//      (0.17, 0.29, 0.19, 0.48),
//      (0.29, 0.58, 0.38, 0.69),
//      (0.58, 0.86, 0.59, 0.90),
//    ]
//    for (left, right, start, end) in bands {
//      reveal.addRect(CGRect(x: rect.width * left, y: rect.height * 0.15,
//                            width: rect.width * (right - left),
//                            height: rect.height * 0.70 * phase(start, end)))
//    }
//    return reveal
//  }
//}
//
//struct BankBackButton: View {
//  let title: String
//  let action: () -> Void
//
//  var body: some View {
//    Button(action: action) {
//      Image(systemName: "chevron.left").frame(minWidth: 32, minHeight: 32)
//    }.accessibilityLabel(title)
//  }
//}
//
//extension View {
//  func bankEntrance(when ready: Bool = true, delay: Double = 0) -> some View {
//    modifier(BankEntrance(ready: ready, delay: delay))
//  }
//}
//
//private struct BankEntrance: ViewModifier {
//  let ready: Bool
//  let delay: Double
//  @Environment(\.accessibilityReduceMotion) private var reduce
//  @State private var appeared = false
//
//  func body(content: Content) -> some View {
//    let visible = reduce || (ready && appeared)
//    content
//      .opacity(visible ? 1 : 0)
//      .offset(y: visible ? 0 : 10)
//      .animation(reduce ? nil : .smooth(duration: 0.33).delay(delay), value: visible)
//      .onAppear { appeared = true }
//  }
//}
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
  @Environment(\.colorScheme) private var colorScheme
  @State private var qrDraft: PaymentQR?
  @State private var scanner = false
  @State private var servicesPath: [ServicePage] = []
  @Environment(\.accessibilityReduceMotion) private var reduce
  @AppStorage("home.recentCount") private var recentCount = 3
  @State private var settings = false
  @State private var transfer = false
  @State private var tab = BankTab.home
  @AppStorage("appearance.theme") private var theme = AppTheme.system
  @State private var showingCard = false
  @State private var introFinished = false
  @State private var introProgress: CGFloat = 0
  @State private var introGlint = false
  @State private var backVisible = false
  @State private var revealDetails = false
  @State private var page = 0
  /// Значение для анимации «накрутки» баланса (в тех же единицах, что и bank.balance).
  @State private var counted: Double = 0
  private var card: CardKind { .at(page) }

  private var accountContext: String {
    bank.profile.rawValue + (bank.remote ? "@" + bank.address : "@local")
  }

  @AppStorage("home.hideBalance") private var hideBalance = false

  private var home: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        homeHeader.bankEntrance(when: introFinished)
        accountOverview
        if bank.pending != nil { Label("Ожидаем подтверждения сервера", systemImage: "clock") }
        if let problem = bank.problem { Label(problem, systemImage: "exclamationmark.triangle") }
        GoalCard(profile: bank.profile, defaults: bank.defaults).id(bank.profile)
          .bankEntrance(when: introFinished, delay: 0.52)
        HStack {
          Text("Последние операции").font(.headline)
          Spacer()
          NavigationLink("Все операции") { HistoryView(bank: bank) }
        }
        ForEach(bank.history.prefix(max(1, min(5, recentCount)))) { op in
          OperationRow(op: op, profile: bank.profile)
        }
      }
      .padding(22)
      // Запас снизу: контент не прячется под док и кнопку QR.
      .padding(.bottom, 56)
    }.background(Ink.background).foregroundStyle(Color.primary)
  }

  private var homeHeader: some View {
    HStack(spacing: 8) {
      Button { tab = .profile } label: {
        HStack(spacing: 10) {
          profileAvatar
          VStack(alignment: .leading, spacing: 3) {
            Text("KNFinance").font(.headline.weight(.bold)).tracking(-0.35)
            Text(bank.profile.name).font(.subheadline).foregroundStyle(.secondary)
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
      NavigationLink {
        AccountUpdates(bank: bank).bankEntrance()
      } label: {
        headerIcon("bell")
      }.accessibilityLabel("Уведомления")
      NavigationLink {
        HistoryView(bank: bank, searchOnly: true)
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
      .foregroundStyle(Ink.red)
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
  }

  private var demoCardBalance: Int64 {
    let balance = bank.balance
    let wallet = balance / 5
    let premium = balance / 4
    switch card {
    case .wallet: return wallet
    case .physical: return balance - wallet - premium
    case .premium: return premium
    }
  }

  private var cardAccount: some View {
    HStack(spacing: 10) {
      Circle().fill(card.glow(in: theme.scheme ?? colorScheme, locked: bank.isLocked(card)))
        .frame(width: 7, height: 7).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 2) {
        Text(card.name).font(.subheadline.weight(.semibold))
          .contentTransition(.opacity)
        // Раньше было "Демо-баланс карты" — в видео выглядело как несходящаяся сумма.
        Text("Баланс карты").font(.caption2).foregroundStyle(.secondary)
      }
      Spacer(minLength: 6)
      Text(hideBalance ? "••••••" : bank.remote && !bank.hasSnapshot ? "—" : money(demoCardBalance))
        .font(.subheadline.weight(.semibold)).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.7)
        .contentTransition(reduce || hideBalance ? .identity : .numericText(value: Double(demoCardBalance)))
        .accessibilityIdentifier("cardBalance")
    }
    .padding(.horizontal, 14).padding(.vertical, 9)
    .background(.thinMaterial, in: .rect(cornerRadius: 14))
    .animation(reduce ? nil : .easeInOut(duration: 0.28), value: card)
    .animation(reduce || hideBalance ? nil : .easeInOut(duration: 0.28), value: demoCardBalance)
    .transaction { if hideBalance { $0.animation = nil } }
  }

  private var balanceHeader: some View {
    VStack(alignment: .leading, spacing: 2) {
      HStack {
        Text("Доступный баланс").font(.subheadline.weight(.medium)).foregroundStyle(.secondary)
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
      .onChange(of: introFinished) {
        if introFinished {
          withAnimation(.easeOut(duration: 1.4)) { counted = Double(bank.balance) }
        }
      }
      .onChange(of: bank.balance) {
        if introFinished {
          withAnimation(.easeOut(duration: 0.6)) { counted = Double(bank.balance) }
        }
      }
    }
    .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 13)
    .background {
      let shape = RoundedRectangle(cornerRadius: 20)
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
      balanceHeader.bankEntrance(when: introFinished, delay: 0.12)
      CardCarousel(bank: bank, page: $page) { showingCard = true }
        .padding(.horizontal, -22)
        .background {
          if card == .premium {
            CardBackdrop(kind: card, locked: bank.isLocked(card))
          }
        }.bankEntrance(when: introFinished, delay: 0.24)
      cardAccount.bankEntrance(when: introFinished, delay: 0.32)
      if bank.isLocked(card) { Label("Карта заблокирована", systemImage: "lock.fill") }
      ViewThatFits(in: .horizontal) {
        HStack(spacing: 8) { quickActions }
        VStack(spacing: 8) { quickActions }
      }.bankEntrance(when: introFinished, delay: 0.42)
    }
    .background {
      if card != .premium {
        // Extend the card's existing backdrop behind the balance without changing the layout.
        CardBackdrop(kind: card, locked: bank.isLocked(card))
          .id(card).transition(.opacity)
          .padding(.horizontal, -22)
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
      ReceiveQR(profile: bank.profile).bankEntrance()
    } label: {
      quickLabel("Получить", "arrow.down.left")
    }
    Button {
      scanner = true
    } label: {
      quickLabel("По QR", "qrcode.viewfinder")
    }
    .sensoryFeedback(.impact(weight: .light), trigger: scanner) { _, new in new }
  }

  private func quickLabel(_ title: String, _ icon: String, primary: Bool = false) -> some View {
    VStack(spacing: 6) {
      // Фиксированная высота иконки и всей кнопки: все три кнопки теперь одного размера.
      Image(systemName: icon).font(.headline).frame(height: 22)
      Text(title).font(.subheadline.weight(.semibold)).fixedSize(horizontal: true, vertical: false)
    }.padding(10).frame(maxWidth: .infinity, minHeight: 76)
      .foregroundStyle(primary ? Color.white : Color.primary)
      .background(primary ? Ink.red : Ink.surface, in: .rect(cornerRadius: 14))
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
            Button { revealDetails.toggle() } label: {
              Image(systemName: revealDetails ? "eye.slash" : "eye")
                .contentTransition(reduce ? .identity : .symbolEffect(.replace))
                .animation(reduce ? nil : .easeOut(duration: 0.22), value: revealDetails)
                .frame(width: 44, height: 44).background(.thinMaterial, in: Circle())
            }.accessibilityLabel(revealDetails ? "Скрыть реквизиты" : "Показать реквизиты")
          }
          VStack(alignment: .leading, spacing: 9) {
            Text("Номер карты").font(.caption).foregroundStyle(.secondary)
            Text(revealDetails ? card.demoNumber(bank.profile) : "••••  ••••  ••••  " + card.digits(bank.profile))
              .font(.headline.monospacedDigit()).lineLimit(1).minimumScaleFactor(0.7)
            Divider()
            Text("Владелец").font(.caption).foregroundStyle(.secondary)
            Text(revealDetails ? bank.profile.cardholder : "••••  •••••••").font(.subheadline.weight(.medium))
          }.padding(14).background(Ink.background, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(.primary.opacity(0.10)) }
          Label(bank.isLocked(card) ? "Карта заблокирована" : "Карта активна",
                systemImage: bank.isLocked(card) ? "lock.fill" : "lock.open").font(.subheadline)
          Button(bank.isLocked(card) ? "Разблокировать карту" : "Заблокировать карту") {
            withAnimation(reduce ? nil : .easeInOut(duration: 0.28)) { bank.toggleCard(card) }
          }.buttonStyle(.bordered)
        }.padding().frame(maxWidth: .infinity, alignment: .leading)
            .background(Ink.surface, in: .rect(cornerRadius: 18)).padding(.horizontal)
          .bankEntrance(delay: 0.08)
        Text("Блокировка действует на карточные операции. Переводы со счёта остаются доступны.")
          .font(.footnote).foregroundStyle(.secondary).padding(.horizontal)
      }.padding(.vertical)
    }.background(Ink.background).navigationTitle("Карта")
  }

  private var profileScreen: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        profileHero.bankEntrance()

        HStack(spacing: 10) {
          NavigationLink {
            ReceiveQR(profile: bank.profile).bankEntrance()
          } label: {
            profileShortcut("Мой QR", "qrcode")
          }
          NavigationLink {
            BankHelp().bankEntrance()
          } label: {
            profileShortcut("Помощь", "questionmark.bubble")
          }
        }.bankEntrance(delay: 0.05)

        VStack(alignment: .leading, spacing: 8) {
          Text("Аккаунт").font(.headline)
          VStack(spacing: 0) {
            LabeledContent {
              Text(bank.remote ? "Демо API" : "На устройстве").foregroundStyle(.secondary)
            } label: {
              Label("Режим", systemImage: bank.remote ? "network" : "iphone")
            }.padding(14)
            Divider().padding(.horizontal, 14)
            Button { settings = true } label: {
              profileLink("Демо-настройки", "slider.horizontal.3")
            }
          }.background(Ink.surface, in: .rect(cornerRadius: 17))
        }.bankEntrance(delay: 0.06)

        VStack(alignment: .leading, spacing: 8) {
          Text("Приложение").font(.headline)
          VStack(spacing: 0) {
            HStack(spacing: 8) {
              Label("Тема", systemImage: "circle.lefthalf.filled")
              Spacer(minLength: 4)
              Picker("Тема", selection: $theme) {
                ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
              }
              .labelsHidden().pickerStyle(.menu).accessibilityIdentifier("theme")
            }.padding(.horizontal, 14).frame(minHeight: 46)
            Divider().padding(.horizontal, 14)
            NavigationLink {
              HomePreferences().bankEntrance()
            } label: {
              profileLink("Параметры главной", "slider.horizontal.3")
            }
            Divider().padding(.horizontal, 14)
            NavigationLink {
              AccountUpdates(bank: bank).bankEntrance()
            } label: {
              profileLink("Уведомления", "bell")
            }
            Divider().padding(.horizontal, 14)
            NavigationLink {
              JournalView().bankEntrance()
            } label: {
              profileLink("Личный журнал", "book")
            }
          }.background(Ink.surface, in: .rect(cornerRadius: 17))
        }.bankEntrance(delay: 0.12)
      }.padding(20)
    }
    .buttonStyle(.plain)
    .background(Ink.background)
    .navigationTitle("Профиль")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarLeading) {
        BankBackButton(title: "Назад") { tab = .home }
      }
    }
  }

  private var profileHero: some View {
    VStack(alignment: .leading, spacing: 16) {
      avatar(size: 58)
      VStack(alignment: .leading, spacing: 4) {
        Text(bank.profile.name).font(.title.weight(.bold))
        Text(bank.profile.cardholder).font(.caption.weight(.medium))
          .tracking(1.2).foregroundStyle(.white.opacity(0.76))
      }
    }
    .foregroundStyle(.white)
    .padding(18).frame(maxWidth: .infinity, alignment: .leading)
    .background {
      let shape = RoundedRectangle(cornerRadius: 24)
      shape.fill(LinearGradient(
        colors: [Color(red: 0.29, green: 0.04, blue: 0.10), Color(white: 0.07)],
        startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay {
          CardBackdrop(kind: .physical, locked: false, isProfileHeader: true)
            .environment(\.colorScheme, .dark)
            .opacity(0.36)
        }
        .overlay(alignment: .trailing) {
          Color.white.opacity(0.21)
            .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
            .frame(width: 108, height: 108).padding(.trailing, 14)
            .accessibilityHidden(true)
        }
        .clipShape(shape)
    }
  }

  private func profileShortcut(_ title: String, _ icon: String) -> some View {
    VStack(alignment: .leading, spacing: 11) {
      Image(systemName: icon).font(.system(size: 19, weight: .medium)).foregroundStyle(Ink.red)
      Text(title).font(.subheadline.weight(.semibold))
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(14).background(Ink.surface, in: .rect(cornerRadius: 16))
    .accessibilityElement(children: .combine)
  }

  private func profileLink(_ title: String, _ icon: String) -> some View {
    HStack {
      Label(title, systemImage: icon)
      Spacer(minLength: 8)
      Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
    }.padding(14).contentShape(Rectangle())
  }

  var body: some View {
    VStack(spacing: 0) {
      TabView(selection: $tab) {
        NavigationStack {
          home
            .navigationDestination(isPresented: $showingCard) { cardDetails }
        }
          .toolbar(.hidden, for: .tabBar).tabItem { Label("Главная", systemImage: "house") }.tag(
            BankTab.home)
        NavigationStack {
          TransferHub(bank: bank, send: { transfer = true }, scan: { scanner = true })
        }.toolbar(.hidden, for: .tabBar).tabItem {
          Label("Переводы", systemImage: "arrow.left.arrow.right")
        }.tag(BankTab.transfers)
        NavigationStack { HistoryView(bank: bank) }
          .toolbar(.hidden, for: .tabBar).tabItem {
            Label("История", systemImage: "clock.arrow.circlepath")
          }.tag(BankTab.history)
        NavigationStack { profileScreen }
          .toolbar(.hidden, for: .tabBar)
          .tabItem { Label("Профиль", systemImage: "person.crop.circle") }
          .tag(BankTab.profile)
        Services(
          bank: bank, path: $servicesPath, theme: $theme, scan: { scanner = true },
          configure: { settings = true }
        )
        .toolbar(.hidden, for: .tabBar).tabItem { Label("Ещё", systemImage: "ellipsis.circle") }
        .tag(
          BankTab.more)
      }
    }
    .safeAreaInset(edge: .bottom, spacing: 0) {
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
    }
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
              .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
              .mask(MonogramReveal(progress: introProgress))
              .clipShape(Circle())
            }.frame(width: 138, height: 138)
            Text("KNFinance").font(.title2.weight(.semibold)).tracking(1.6)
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
      withAnimation(.linear(duration: 1.15)) { introProgress = 1 }
      do {
        try await Task.sleep(for: .milliseconds(760))
        withAnimation(.easeInOut(duration: 0.78)) { introGlint = true }
        try await Task.sleep(for: .milliseconds(1170))
      } catch { return }
      withAnimation(.easeOut(duration: 0.26)) { introFinished = true }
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
      .strokedPath(StrokeStyle(lineWidth: rect.width * 0.058))
    var reveal = rim
    let bands: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
      (0.17, 0.29, 0.19, 0.48),
      (0.29, 0.58, 0.38, 0.69),
      (0.58, 0.86, 0.59, 0.90),
    ]
    for (left, right, start, end) in bands {
      reveal.addRect(CGRect(x: rect.width * left, y: rect.height * 0.15,
                            width: rect.width * (right - left),
                            height: rect.height * 0.70 * phase(start, end)))
    }
    return reveal
  }
}

struct BankBackButton: View {
  let title: String
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      Image(systemName: "chevron.left").frame(minWidth: 32, minHeight: 32)
    }.accessibilityLabel(title)
  }
}

extension View {
  func bankEntrance(when ready: Bool = true, delay: Double = 0) -> some View {
    modifier(BankEntrance(ready: ready, delay: delay))
  }
}

private struct BankEntrance: ViewModifier {
  let ready: Bool
  let delay: Double
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var appeared = false

  func body(content: Content) -> some View {
    let visible = reduce || (ready && appeared)
    content
      .opacity(visible ? 1 : 0)
      .offset(y: visible ? 0 : 16)
      .animation(reduce ? nil : .smooth(duration: 0.45).delay(delay), value: visible)
      .onAppear { appeared = true }
  }
}
