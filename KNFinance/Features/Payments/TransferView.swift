//
//  TransferView.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import SwiftUI

struct OperationRow: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let op: Operation
  let profile: Profile
  var body: some View {
    NavigationLink {
      ScrollView { Receipt(op: op, profile: profile).padding().bankEntrance() }
        .background(Ink.background).navigationTitle("Квитанция").pushedScreen()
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
  private var incoming: Bool { op.signed(profile) > 0 }
  private var category: SpendCategory { op.category(for: profile) }
  private var tint: Color { incoming ? Ink.positive : category.tint }
  var name: some View {
    HStack(spacing: 12) {
      if let provider = Provider.with(recipient: op.recipient) {
        ProviderBadge(provider: provider, size: 40)
      } else {
        MarkBadge(symbol: symbol, size: 40)
      }
      VStack(alignment: .leading, spacing: 2) {
        Text(op.counterparty(profile)).font(.headline).lineLimit(1)
        Text(op.method(for: profile))
          .font(.caption).foregroundStyle(Ink.secondary).lineLimit(1)
        HStack(spacing: 4) {
          Text(category.title)
          Text("·")
          Text(op.time, format: .dateTime.day().month(.abbreviated).hour().minute())
        }
        .font(.caption2).foregroundStyle(Ink.secondary).lineLimit(1)
      }
    }
  }
  private var symbol: String {
    if let provider = Provider.with(recipient: op.recipient) { return provider.symbol }
    if category == .transfers { return incoming ? "arrow.down.left" : "arrow.up.right" }
    return category.symbol
  }
  var amount: some View {
    Text((op.signed(profile) > 0 && !hidesAmounts ? "+" : "") + money(op.signed(profile), hidden: hidesAmounts))
      .font(.subheadline.weight(.semibold))
      .foregroundStyle(incoming ? Ink.positiveText : Color.primary)
      .monospacedDigit()
  }
}

struct HistoryView: View {
  private enum Direction: String, CaseIterable {
    case all = "Все"
    case incoming = "Входящие"
    case outgoing = "Исходящие"
  }
  @State private var direction = Direction.all
  @State private var period = PeriodFilter.all
  @State private var method = PaymentMethodFilter.all
  @State private var query = ""
  @State private var barReady = false
  @State private var statement: URL?
  @FocusState private var searchFocused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduce
  let bank: Bank
  var searchOnly = false

  var body: some View {
    if searchOnly {
      results
        .navigationTitle("Поиск операций")
        .navigationBarTitleDisplayMode(.inline)
        .task {
          do { try await Task.sleep(for: .milliseconds(280)) } catch { return }
          searchFocused = true
        }
    } else {
      results.navigationTitle("История")
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Имя, сумма или операция")
        .toolbar {
          ToolbarItemGroup(placement: .topBarTrailing) {
            NavigationLink {
              AnalyticsView(bank: bank).pushedScreen()
            } label: {
              Image(systemName: "chart.pie")
            }.accessibilityLabel("Аналитика").accessibilityIdentifier("history.analytics")
            if let statement {
              ShareLink(item: statement, preview: SharePreview("Выписка KNFinance")) {
                Image(systemName: "doc.text")
              }.accessibilityLabel("Выписка в PDF").accessibilityIdentifier("history.statement")
            }
          }
        }
        .task(id: bank.history.count) {
          statement = try? StatementPDF.render(bank.history, profile: bank.profile)
        }
    }
  }

  private var results: some View {
    let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
    let matches = bank.history.filter {
      let incoming = $0.recipient == bank.profile.rawValue
      return (direction == .all || (direction == .incoming) == incoming)
        && period.contains($0.time) && method.matches($0, for: bank.profile)
        && (search.isEmpty
          || [$0.title, $0.counterparty(bank.profile), money($0.amount), $0.id].joined(
            separator: " "
          )
          .localizedCaseInsensitiveContains(search))
    }
    let groups = Dictionary(grouping: matches) { Calendar.current.startOfDay(for: $0.time) }
    let incoming = bank.history.filter { $0.recipient == bank.profile.rawValue }.count
    return List {
      if searchOnly {
        HStack(spacing: 10) {
          Image(systemName: "magnifyingglass").foregroundStyle(Ink.secondary).accessibilityHidden(true)
          TextField("Имя, сумма или операция", text: $query)
            .focused($searchFocused).submitLabel(.search)
            .onSubmit { searchFocused = false }
            .accessibilityIdentifier("operationSearch")
          if !query.isEmpty {
            Button { query = ""; searchFocused = true } label: {
              Image(systemName: "xmark.circle.fill").foregroundStyle(Ink.secondary)
            }.buttonStyle(.plain).accessibilityLabel("Очистить поиск")
          }
        }.padding(.vertical, 6).listRowBackground(Ink.surface)
      }
      if !searchOnly && !bank.awaitsHistory {
        VStack(alignment: .leading, spacing: 12) {
          Text("Движение по счёту").font(.headline)
          CashflowChart(flows: DailyFlow.aggregate(bank.history, for: bank.profile))
          GeometryReader { proxy in
            let share = CGFloat(incoming) / CGFloat(max(1, bank.history.count))
            ZStack(alignment: .leading) {
              Capsule().fill(bank.history.isEmpty ? Color.secondary.opacity(0.2) : Ink.spending)
              Rectangle().fill(Ink.positive)
                .frame(width: proxy.size.width * share * (barReady ? 1 : 0))
            }.clipShape(Capsule())
          }.frame(height: 8).accessibilityHidden(true)
          HStack {
            Label("Входящие · \(incoming)", systemImage: "arrow.down.left")
              .foregroundStyle(Ink.positiveText)
            Spacer()
            Label("Исходящие · \(bank.history.count - incoming)", systemImage: "arrow.up.right")
              .foregroundStyle(Ink.secondary)
          }.font(.caption.weight(.semibold))
          Picker("Направление", selection: $direction) {
            ForEach(Direction.allCases, id: \.self) { Text($0.rawValue).tag($0) }
          }.pickerStyle(.segmented)
          HStack(spacing: 8) {
            Menu {
              Picker("Период", selection: $period) {
                ForEach(PeriodFilter.allCases, id: \.self) { Text($0.rawValue).tag($0) }
              }
            } label: {
              filterChip(period.rawValue, "calendar", active: period != .all)
            }
            .accessibilityIdentifier("history.period")
            Menu {
              Picker("Способ оплаты", selection: $method) {
                ForEach(PaymentMethodFilter.allCases, id: \.self) { item in
                  Label(item.title, systemImage: item.symbol).tag(item)
                }
              }
            } label: {
              filterChip(method.title, method.symbol, active: method != .all)
            }
            .accessibilityIdentifier("history.method")
            if period != .all || method != .all {
              Button {
                period = .all
                method = .all
              } label: {
                Image(systemName: "xmark").font(.caption.weight(.bold))
                  .frame(width: 30, height: 30).background(Ink.raised, in: Circle())
                  .frame(width: 44, height: 44).contentShape(Rectangle())
              }
              .buttonStyle(.plain)
              .accessibilityLabel("Сбросить фильтры")
            }
          }
          .animation(reduce ? nil : .snappy(duration: 0.2), value: period)
          .animation(reduce ? nil : .snappy(duration: 0.2), value: method)
        }.padding(.vertical, 8).bankEntrance().listRowBackground(Ink.surface)
      }
      if matches.isEmpty {
        let filtered = !search.isEmpty || period != .all || method != .all || direction != .all
        ListStateView(
          kind: bank.historyState(
            empty: filtered ? "Операций по фильтру не найдено" : "Пока нет операций",
            symbol: filtered ? "magnifyingglass" : "clock.arrow.circlepath"),
          retry: { await bank.refresh() }
        )
        .listRowBackground(Color.clear).listRowSeparator(.hidden)
      }
      ForEach(groups.keys.sorted(by: >), id: \.self) { day in
        Section {
          ForEach(groups[day] ?? []) { op in
            OperationRow(op: op, profile: bank.profile).listRowBackground(Ink.surface)
          }
        } header: {
          if searchOnly && search.isEmpty && day == groups.keys.max() {
            Text("Недавние операции")
          } else {
            Text(day, format: .dateTime.day().month(.wide).year())
          }
        }
      }
    }
    .scrollContentBackground(.hidden).scrollDismissesKeyboard(.interactively).background(Ink.background)
    // Запас снизу, чтобы последняя операция не пряталась под док.
    .contentMargins(.bottom, Space.belowBar, for: .scrollContent)
    .onAppear {
      if reduce {
        barReady = true
      } else {
        withAnimation(.easeOut(duration: 0.5).delay(0.1)) { barReady = true }
      }
    }
  }
}

private func filterChip(_ title: String, _ symbol: String, active: Bool) -> some View {
  HStack(spacing: 6) {
    Image(systemName: symbol).font(.caption.weight(.semibold))
    Text(title).font(.caption.weight(.semibold)).lineLimit(1)
    Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).opacity(0.6).accessibilityHidden(true)
  }
  .foregroundStyle(active ? Color.white : Color.primary)
  .padding(.horizontal, 12).padding(.vertical, 8)
  .background(active ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Ink.raised), in: Capsule())
}

/// Квитанция в виде фирменного чека с перфорацией и печатью KN.
struct Receipt: View {
  let op: Operation
  let profile: Profile
  var includeAmount = true
  @State private var done = false
  @Environment(\.accessibilityReduceMotion) private var reduce
  private var date: String {
    op.time.formatted(
      .dateTime.locale(Locale(identifier: "ru_RU")).day().month(.wide).year().hour().minute())
  }
  var body: some View {
    VStack(spacing: 18) {
      VStack(spacing: 0) {
        VStack(spacing: 10) {
          ZStack {
            Circle().strokeBorder(Ink.signature, lineWidth: 1.5).frame(width: 74, height: 74)
              .rotationEffect(.degrees(done && !reduce ? 360 : 0))
              .animation(reduce ? nil : .easeOut(duration: 0.6), value: done)
            Image(systemName: "checkmark").font(.system(size: 26, weight: .bold)).foregroundStyle(.white).accessibilityHidden(true)
              .frame(width: 58, height: 58).background(Ink.red.gradient, in: Circle())
              .scaleEffect(done || reduce ? 1 : 0.4).opacity(done || reduce ? 1 : 0)
              .animation(reduce ? nil : .spring(duration: 0.4, bounce: 0.4).delay(0.05), value: done)
          }
          if includeAmount {
            Text(money(op.signed(profile)))
              .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
              .lineLimit(1).minimumScaleFactor(0.6)
              .padding(.top, 4)
          }
          Text("Операция выполнена").font(.headline)
          Text("Демо-квитанция KNFinance").font(.subheadline).foregroundStyle(Ink.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 22)
        .background(UnevenRoundedRectangle(topLeadingRadius: 24, topTrailingRadius: 24, style: .continuous)
          .fill(Ink.surface))
        .mask(NotchMask(edge: .bottom))
        Perforation().stroke(Ink.hairline, style: StrokeStyle(lineWidth: 1, dash: [4, 5]))
          .frame(height: 1).padding(.horizontal, 22)
          .background(Ink.surface.padding(.horizontal, 11))
        VStack(spacing: 0) {
          row(op.sender == profile.rawValue ? "Получатель" : "Отправитель", op.counterparty(profile))
          if let detail = op.detail { row("Реквизит", detail) }
          if let raw = op.card(for: profile), let card = CardKind(rawValue: raw) { row("Карта", card.name) }
          row("Категория", op.category(for: profile).title)
          row("Комиссия", money(0))
          row("Дата и время", date)
          Text(op.id).font(.caption2.monospaced()).foregroundStyle(Ink.secondary)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 18).padding(.vertical, 14)
        }
        .padding(.top, 6)
        .background(UnevenRoundedRectangle(bottomLeadingRadius: 24, bottomTrailingRadius: 24, style: .continuous)
          .fill(Ink.surface))
        .mask(NotchMask(edge: .top))
      }
      .overlay(alignment: .bottomTrailing) {
        Color.primary.opacity(0.06)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 84, height: 84).rotationEffect(.degrees(-14)).padding(14)
          .accessibilityHidden(true)
      }
      ShareLink(
        item:
          "Демо-квитанция KNFinance\n\(op.title) · \(money(op.amount))\n\(Profile(rawValue: op.sender)?.name ?? op.title) → \(Profile(rawValue: op.recipient)?.name ?? op.title)\(op.detail.map { "\n" + $0 } ?? "")\n\(date)\n\(op.id)"
      ) {
        Label("Поделиться", systemImage: "square.and.arrow.up").secondaryAction()
      }
      .buttonStyle(PressScaleStyle())
    }
    .frame(maxWidth: .infinity)
    .onAppear { done = true }
  }

  private func row(_ title: String, _ value: String) -> some View {
    HStack(alignment: .firstTextBaseline) {
      Text(title).foregroundStyle(Ink.secondary)
      Spacer(minLength: 12)
      Text(value).multilineTextAlignment(.trailing)
    }
    .font(.subheadline)
    .padding(.horizontal, 18).padding(.vertical, 11)
  }
}

/// Линия отрыва чека.
private struct Perforation: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX, y: rect.midY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
    return path
  }
}

/// Маска с полукруглыми вырезами по краям линии отрыва.
private struct NotchMask: View {
  let edge: VerticalEdge
  var body: some View {
    Rectangle()
      .overlay(alignment: edge == .bottom ? .bottomLeading : .topLeading) { hole.offset(x: -11, y: edge == .bottom ? 11 : -11) }
      .overlay(alignment: edge == .bottom ? .bottomTrailing : .topTrailing) { hole.offset(x: 11, y: edge == .bottom ? 11 : -11) }
      .compositingGroup()
  }
  private var hole: some View {
    Circle().frame(width: 22, height: 22).blendMode(.destinationOut)
  }
}

struct TransferView: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let bank: Bank
  let authorize: (String) async -> Bool
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var input = ""
  @State private var recipient: Profile?
  /// Перевод по номеру телефона вместо клиента KNFinance.
  @State private var byPhone = false
  @State private var phone = ""
  @State private var contactName: String?
  @FocusState private var phoneFocused: Bool
  @State private var card = CardKind.physical
  @State private var reviewing = false
  @State private var waiting = false
  @State private var receipt: Operation?
  @State private var error: String?
  @FocusState private var amountFocused: Bool
  init(bank: Bank, qr: PaymentQR? = nil, authorize: @escaping (String) async -> Bool) {
    self.bank = bank
    self.authorize = authorize
    _recipient = State(initialValue: qr?.recipient)
    _input = State(
      initialValue: qr?.amount.map { String(format: "%lld,%02lld", $0 / 100, $0 % 100) } ?? "")
  }
  private var amount: Int64? { LedgerEntry.parseAmount(input) }
  private var hasRecipient: Bool { byPhone ? PhoneNumber(phone) != nil : recipient != nil }
  private var recipientName: String {
    byPhone ? (contactName ?? PhoneNumber(phone)?.display ?? phone) : (recipient ?? bank.profile.other).name
  }
  /// В локальном режиме деньги списываются с выбранной карты.
  private var available: Int64 { bank.remote ? bank.balance : bank.cardBalance(card) }
  private var validation: String? {
    guard !input.isEmpty else { return "Введите сумму перевода." }
    guard let amount else { return "Введите положительную сумму с точностью до двух знаков." }
    return amount > available ? "Недостаточно средств." : nil
  }
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          if reviewing {
            if let receipt {
              Receipt(op: receipt, profile: bank.profile).transition(.blurReplace)
            } else {
              review.transition(.blurReplace)
            }
          } else {
            form.transition(.blurReplace)
          }
        }.padding(Space.screen)
      }.frame(maxWidth: .infinity).background(Ink.background)
        .scrollDismissesKeyboard(.interactively)
        .animation(reduce ? nil : .snappy(duration: 0.28), value: reviewing)
        .animation(reduce ? nil : .snappy(duration: 0.28), value: receipt != nil)
        .navigationTitle(receipt != nil ? "Квитанция" : reviewing ? "Подтверждение" : "Перевод")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            let canReviewBack = reviewing && receipt == nil && bank.pending == nil
            BankBackButton(title: canReviewBack ? "Назад" : "Закрыть") {
              if canReviewBack {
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

  @ViewBuilder private var form: some View {
    SectionTitle("Кому")
    HStack(spacing: 10) {
      let other = bank.profile.other
      let chosen = recipient == other
      Button {
        withAnimation(reduce ? nil : .snappy(duration: 0.22)) { recipient = other; byPhone = false }
        amountFocused = true
      } label: {
        HStack(spacing: 10) {
          Text(String(other.name.prefix(1)))
            .font(.system(size: 16, weight: .semibold, design: .rounded))
            .foregroundStyle(chosen ? Color.white : Color.primary)
            .frame(width: 36, height: 36)
            .background {
              Circle().fill(chosen ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Ink.raised))
            }
          VStack(alignment: .leading, spacing: 1) {
            Text(other.name).font(.subheadline.weight(.semibold))
            Text("Клиент KNFinance").font(.caption2).foregroundStyle(Ink.secondary)
          }
          Spacer(minLength: 4)
          Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 18)).foregroundStyle(chosen ? Ink.red : Color.secondary.opacity(0.5))
            .contentTransition(.symbolEffect(.replace))
        }
        .padding(10)
        .card(Radius.medium)
      }
      .buttonStyle(PressScaleStyle())
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(other.name)
      .accessibilityIdentifier("recipient")
      .accessibilityAddTraits(chosen ? [.isButton, .isSelected] : .isButton)
      Button {
        withAnimation(reduce ? nil : .snappy(duration: 0.22)) {
          byPhone = true
          recipient = nil
        }
        phoneFocused = true
      } label: {
        VStack(spacing: 2) {
          Image(systemName: "phone").font(.system(size: 15, weight: .regular))
          Text("По номеру").font(.caption2)
        }
        .foregroundStyle(byPhone ? Color.white : Ink.secondary)
        .frame(width: 76, height: 56)
        .background {
          RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
            .fill(byPhone ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Color.clear))
          RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
            .strokeBorder(byPhone ? Color.clear : Ink.hairline, style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
      }
      .buttonStyle(PressScaleStyle())
      .disabled(bank.remote)
      .opacity(bank.remote ? 0.4 : 1)
      .accessibilityIdentifier("recipient.phone")
    }
    .sensoryFeedback(.selection, trigger: recipient)
    if byPhone {
      HStack(spacing: 10) {
        VStack(alignment: .leading, spacing: 2) {
          if let contactName {
            Text(contactName).font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
          }
          TextField("+992 90 123 45 67", text: $phone)
            .font(.system(.body, design: .rounded).weight(.medium))
            .keyboardType(.phonePad).textContentType(.telephoneNumber)
            .focused($phoneFocused)
            .onChange(of: phone) { if !phoneFocused { return }; contactName = nil }
            .accessibilityIdentifier("phone.input")
        }
        Spacer(minLength: 4)
        Button {
          ContactPicker.shared.present { contact in
            withAnimation(reduce ? nil : .snappy(duration: 0.22)) {
              phoneFocused = false
              phone = PhoneNumber(contact.phone)?.display ?? contact.phone
              contactName = contact.name
            }
            amountFocused = true
          }
        } label: {
          MarkBadge(symbol: "person.crop.circle.badge.plus", size: 40, round: true)
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("Выбрать из контактов")
      }
      .padding(.horizontal, 14).padding(.vertical, 8)
      .card(Radius.medium)
      .transition(.move(edge: .top).combined(with: .opacity))
      if !phone.isEmpty && PhoneNumber(phone) == nil {
        Text("Номер из 9 цифр или с кодом страны").font(.caption).foregroundStyle(Ink.secondary)
      }
    }

    SectionTitle("Сумма")
    AmountField(text: $input, identifier: "transfer.amount", focus: $amountFocused)
    HStack(spacing: 8) {
      ForEach([50, 100, 200, 500], id: \.self) { value in
        Button { input = String(value) } label: {
          Text("\(value)").font(.footnote.weight(.semibold))
            .frame(maxWidth: .infinity).padding(.vertical, 8)
            .background(Ink.raised, in: Capsule())
        }.buttonStyle(PressScaleStyle())
      }
    }
    if !bank.remote {
      CardSourcePicker(bank: bank, selection: $card)
    }
    Group {
      if let validation {
        Label(validation, systemImage: "info.circle").font(.footnote).foregroundStyle(Ink.secondary)
      } else if let amount {
        Text("После перевода останется " + money(available - amount, hidden: hidesAmounts)).monospacedDigit()
          .font(.subheadline).foregroundStyle(Ink.secondary)
          .accessibilityIdentifier("projection")
      }
    }.frame(maxWidth: .infinity)
    Button {
      error = nil
      reviewing = true
    } label: {
      Text("Продолжить").primaryAction()
    }
    .buttonStyle(PressScaleStyle())
    .disabled(validation != nil || !hasRecipient).opacity(
      validation == nil && hasRecipient ? 1 : 0.55)
  }

  @ViewBuilder private var review: some View {
    VStack(spacing: 8) {
      Text("ВЫ ПЕРЕВОДИТЕ").font(.caption2.weight(.semibold)).tracking(1.6).foregroundStyle(Ink.secondary)
      Text(money(amount ?? 0))
        .font(.system(.largeTitle, design: .rounded, weight: .bold)).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.6)
    }
    .frame(maxWidth: .infinity).padding(.top, 4)
    VStack(spacing: 0) {
      LabeledContent("Получатель", value: recipientName).padding(16)
      if byPhone, contactName != nil, let number = PhoneNumber(phone) {
        Divider().overlay(Ink.hairline).padding(.horizontal, 16)
        LabeledContent("Телефон", value: number.display).padding(16)
      }
      Divider().overlay(Ink.hairline).padding(.horizontal, 16)
      if !bank.remote {
        LabeledContent("Списать с") {
          HStack(spacing: 8) {
            MiniCard(card: card, digits: card.digits(bank.profile), width: 32)
            Text(card.name)
          }
        }.padding(16)
        Divider().overlay(Ink.hairline).padding(.horizontal, 16)
      }
      LabeledContent("Комиссия", value: money(0)).padding(16)
      Divider().overlay(Ink.hairline).padding(.horizontal, 16)
      LabeledContent("Итого к списанию", value: money(amount ?? 0)).padding(16)
        .fontWeight(.semibold)
    }.card(Radius.panel)
    if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(Ink.warning) }
    if waiting {
      ProgressView("Отправляем перевод…").frame(maxWidth: .infinity)
    } else if bank.pending != nil {
      Button("К счёту") { dismiss() }
    } else {
      Button(action: confirm) { Text("Подтвердить").primaryAction() }
        .buttonStyle(PressScaleStyle())
    }
  }

  private func confirm() {
    guard !waiting, receipt == nil, let amount else { return }
    guard byPhone || recipient != nil else { return }
    waiting = true
    error = nil
    Task {
      defer { waiting = false }
      guard await authorize("Подтвердите перевод \(money(amount))") else {
        error = "Перевод не подтверждён."
        return
      }
      do {
        let result: Operation
        if byPhone {
          result = try bank.sendToPhone(amount: amount, phone: phone, name: contactName, card: card)
        } else if let recipient {
          result = try await bank.submit(
            amount: amount, recipient: recipient, card: bank.remote ? nil : card)
        } else {
          return
        }
        withAnimation(reduce ? nil : .easeOut(duration: 0.24)) { receipt = result }
      } catch { self.error = error.localizedDescription }
    }
  }
}
