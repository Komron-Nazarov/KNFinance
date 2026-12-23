//
//  PaymentsView.swift
//  KNFinance
//
//  Оплата услуг: каталог, форма платежа, шаблоны.
//

import SwiftUI

/// Черновик платежа: поставщик может определиться по номеру телефона.
struct PaymentDraft: Identifiable {
  let id = UUID()
  var provider: Provider?
  var account = ""
  var amount = ""

  static func template(_ template: PaymentTemplate) -> PaymentDraft {
    PaymentDraft(
      provider: template.provider, account: template.account,
      amount: String(format: "%lld,%02lld", template.amount / 100, template.amount % 100))
  }
}

/// Блок «Оплата услуг» в разделе платежей.
struct PaymentsSection: View {
  let bank: Bank
  let open: (PaymentDraft) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      if !bank.templates.isEmpty {
        SectionTitle("Шаблоны")
        ScrollView(.horizontal) {
          HStack(spacing: 10) {
            ForEach(bank.templates) { template in
              Button { open(.template(template)) } label: { TemplateChip(template: template) }
                .buttonStyle(PressScaleStyle())
                .contextMenu {
                  Button("Удалить шаблон", systemImage: "trash", role: .destructive) {
                    withAnimation { bank.removeTemplate(template) }
                  }
                }
            }
          }.padding(.horizontal, Space.screen).padding(.vertical, 2)
        }
        .scrollIndicators(.hidden).padding(.horizontal, -Space.screen)
      }

      SectionTitle("Оплата услуг").padding(.top, 6)
      Button { open(PaymentDraft()) } label: { topUpBanner }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("payments.topup")

      VStack(spacing: 0) {
        let groups = PaymentGroup.allCases.filter { $0 != .mobile }
        ForEach(Array(groups.enumerated()), id: \.element) { index, group in
          NavigationLink {
            ProviderList(group: group, open: open).bankEntrance()
          } label: {
            GroupRow(group: group)
          }.buttonStyle(.plain)
          if index < groups.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 66) }
        }
      }
      .card(Radius.panel)
    }
  }

  /// Пополнение телефона: графитовая плитка с красным свечением и монограммами операторов.
  private var topUpBanner: some View {
    HStack(spacing: 14) {
      ZStack {
        ForEach(Array(Provider.all.filter { $0.group == .mobile }.enumerated()), id: \.element.id) { index, provider in
          Text(provider.mark ?? "")
            .font(.system(size: 12, weight: .bold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: 26, height: 26)
            .background(Circle().fill(Color(white: 0.16)))
            .overlay(Circle().strokeBorder(Ink.platinum.opacity(0.6), lineWidth: 0.75))
            .offset(x: CGFloat(index) * 13 - 19)
        }
      }
      .frame(width: 66, height: 30)
      VStack(alignment: .leading, spacing: 3) {
        Text("Пополнить телефон").font(.headline)
        Text("Оператор определится по номеру").font(.caption).foregroundStyle(.white.opacity(0.6))
      }
      Spacer(minLength: 4)
      Image(systemName: "arrow.up.right").font(.system(size: 14, weight: .bold))
        .frame(width: 32, height: 32)
        .background(Ink.red.gradient, in: Circle())
    }
    .foregroundStyle(.white)
    .padding(16)
    .background {
      ZStack {
        LinearGradient(colors: [Color(white: 0.13), Color(white: 0.05)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        RadialGradient(colors: [Ink.red.opacity(0.45), .clear],
                       center: .bottomTrailing, startRadius: 0, endRadius: 190)
      }
    }
    .clipShape(.rect(cornerRadius: Radius.panel, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
      .strokeBorder(.white.opacity(0.10), lineWidth: 0.5))
  }
}

private struct TemplateChip: View {
  let template: PaymentTemplate
  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      if let provider = template.provider {
        ProviderBadge(provider: provider, size: 34)
      }
      VStack(alignment: .leading, spacing: 2) {
        Text(template.name).font(.subheadline.weight(.semibold)).lineLimit(1)
        Text(money(template.amount)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
      }
    }
    .padding(12).frame(width: 128, alignment: .leading)
    .card(Radius.card)
  }
}

/// «1 поставщик», «3 поставщика», «5 поставщиков».
func providersCount(_ count: Int) -> String {
  let tail = count % 100
  let last = count % 10
  let word = (11...14).contains(tail) ? "поставщиков"
    : last == 1 ? "поставщик" : (2...4).contains(last) ? "поставщика" : "поставщиков"
  return "\(count) \(word)"
}

private struct GroupRow: View {
  let group: PaymentGroup
  var body: some View {
    HStack(spacing: 14) {
      GlyphBadge(symbol: group.symbol, size: 38)
      VStack(alignment: .leading, spacing: 2) {
        Text(group.title).font(.subheadline.weight(.semibold))
        Text(providersCount(Provider.all.filter { $0.group == group }.count))
          .font(.caption).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
      Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
    }
    .padding(.horizontal, 14).padding(.vertical, 12)
    .contentShape(Rectangle())
  }
}

/// Список поставщиков одной группы.
struct ProviderList: View {
  let group: PaymentGroup
  let open: (PaymentDraft) -> Void

  var body: some View {
    ScrollView {
      VStack(spacing: 0) {
        let providers = Provider.all.filter { $0.group == group }
        ForEach(Array(providers.enumerated()), id: \.element.id) { index, provider in
          Button { open(PaymentDraft(provider: provider)) } label: {
            HStack(spacing: 14) {
              ProviderBadge(provider: provider, size: 42)
              VStack(alignment: .leading, spacing: 2) {
                Text(provider.name).font(.headline)
                Text("Без комиссии · " + provider.fieldTitle.lowercased())
                  .font(.caption).foregroundStyle(.secondary)
              }
              Spacer()
              Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
            }
            .padding(14).contentShape(Rectangle())
          }
          .buttonStyle(.plain)
          if index < providers.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 70) }
        }
      }
      .card(Radius.panel)
      .padding(Space.screen)
    }
    .background(Ink.background)
    .navigationTitle(group.title)
  }
}

/// Значок поставщика в стиле бренда: графитовый сквиркл с золотой гранью.
struct ProviderBadge: View {
  let provider: Provider
  var size: CGFloat = 44
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    let dark = scheme == .dark
    let shape = RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
    Group {
      if let mark = provider.mark {
        Text(mark).font(.system(size: size * 0.42, weight: .bold, design: .rounded))
      } else {
        Image(systemName: provider.symbol).font(.system(size: size * 0.38, weight: .semibold))
      }
    }
    .foregroundStyle(dark ? Color.white : Color(white: 0.12))
    .frame(width: size, height: size)
    .background {
      shape.fill(LinearGradient(colors: dark ? [Color(white: 0.22), Color(white: 0.07)] : [.white, Color(white: 0.9)],
                                startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay(shape.strokeBorder(
          LinearGradient(colors: dark ? [Ink.platinum.opacity(0.9), Ink.platinum.opacity(0.15)]
                                      : [Color.black.opacity(0.14), Color.black.opacity(0.04)],
                         startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.8))
    }
    .accessibilityHidden(true)
  }
}

/// Форма платежа с подтверждением и квитанцией.
struct PaymentForm: View {
  let bank: Bank
  let authorize: (String) async -> Bool
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var fixed: Provider?
  @State private var account: String
  @State private var input: String
  @State private var receipt: Operation?
  @State private var error: String?
  @State private var paying = false
  @State private var saved = false
  @State private var card = CardKind.physical
  @FocusState private var focus: Field?
  private enum Field { case account, amount }

  init(bank: Bank, draft: PaymentDraft, authorize: @escaping (String) async -> Bool) {
    self.bank = bank
    self.authorize = authorize
    _fixed = State(initialValue: draft.provider)
    let phone = draft.provider == nil || draft.provider?.field == .phone
    _account = State(initialValue: phone ? Self.groupPhone(draft.account) : draft.account)
    _input = State(initialValue: draft.amount)
  }

  /// Для пополнения телефона оператор определяется по коду номера.
  private var provider: Provider? {
    if let fixed { return fixed }
    return Provider.mobile(for: Provider.digits(account))
  }
  private var isPhone: Bool { fixed == nil || fixed?.field == .phone }
  private var amount: Int64? { LedgerEntry.parseAmount(input) }
  private var normalized: String? { provider?.normalize(account) }

  private var validation: String? {
    if isPhone && provider == nil && Provider.digits(account).count >= 2 {
      return "Не удалось определить оператора по номеру."
    }
    guard let provider else { return "Введите номер телефона." }
    guard normalized != nil else { return "Проверьте \(provider.fieldTitle.lowercased())." }
    guard !input.isEmpty else { return "Введите сумму." }
    guard let amount else { return "Сумма с точностью до двух знаков." }
    if amount > bank.cardBalance(card) { return "На карте «\(card.name)» недостаточно средств." }
    if let limit = bank.dailyLimit, amount > limit - bank.spentToday() {
      return "Сумма превышает суточный лимит."
    }
    return nil
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          if let receipt {
            Receipt(op: receipt, profile: bank.profile).transition(.opacity)
            Button {
              guard let provider, let normalized, let amount else { return }
              bank.saveTemplate(PaymentTemplate(
                providerID: provider.id, account: normalized, amount: amount,
                name: provider.name))
              saved = true
            } label: {
              Label(saved ? "Шаблон сохранён" : "Сохранить как шаблон",
                    systemImage: saved ? "checkmark" : "star")
                .secondaryAction()
            }
            .buttonStyle(PressScaleStyle()).disabled(saved)
            .sensoryFeedback(.success, trigger: saved)
          } else {
            header
            accountField
            amountField
            CardSourcePicker(bank: bank, selection: $card)
            summary
            if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(Ink.redText) }
            Button(action: pay) {
              Group {
                if paying { ProgressView().tint(.white) } else {
                  Text(amount.map { "Оплатить " + money($0) } ?? "Оплатить")
                }
              }.primaryAction()
            }
            .buttonStyle(PressScaleStyle())
            .disabled(validation != nil || paying)
            .opacity(validation == nil ? 1 : 0.55)
            .accessibilityIdentifier("payment.pay")
          }
        }.padding(Space.screen)
      }
      .background(Ink.background)
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(receipt == nil ? (fixed?.name ?? "Пополнение телефона") : "Квитанция")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          BankBackButton(title: "Закрыть") { dismiss() }.disabled(paying)
        }
      }
      .onAppear { focus = account.isEmpty ? .account : nil }
    }
    .interactiveDismissDisabled(paying)
  }

  private var header: some View {
    HStack(spacing: 14) {
      if let provider {
        ProviderBadge(provider: provider, size: 52).transition(.scale.combined(with: .opacity))
      } else {
        Image(systemName: "iphone.gen3").font(.system(size: 22, weight: .semibold))
          .frame(width: 52, height: 52)
          .card(Radius.card)
      }
      VStack(alignment: .leading, spacing: 3) {
        Text(provider?.name ?? "Оператор определится по номеру").font(.headline)
        Text("Комиссия 0 с. · зачисление сразу").font(.caption).foregroundStyle(.secondary)
      }
    }
    .animation(reduce ? nil : .spring(duration: 0.35), value: provider?.id)
  }

  private var accountField: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(isPhone ? "Номер телефона" : (provider?.fieldTitle ?? "")).font(.caption.weight(.semibold))
        .foregroundStyle(.secondary)
      HStack(spacing: 8) {
        if isPhone { Text("+992").font(.title3.weight(.semibold)).foregroundStyle(.secondary) }
        TextField(provider?.placeholder ?? "90 123 45 67", text: $account)
          .font(.title3.weight(.semibold)).monospacedDigit()
          .keyboardType(.numberPad).textContentType(isPhone ? .telephoneNumber : nil)
          .focused($focus, equals: .account)
          .accessibilityIdentifier("payment.account")
          .onChange(of: focus) { old, _ in
            // Номер красиво группируется, когда пользователь закончил ввод.
            if old == .account, isPhone { account = Self.groupPhone(account) }
          }
        if normalized != nil {
          Image(systemName: "checkmark.circle.fill").foregroundStyle(Ink.positive)
            .transition(.scale.combined(with: .opacity))
        }
      }
      .padding(16).card(Radius.card)
      .animation(reduce ? nil : .spring(duration: 0.3), value: normalized != nil)
    }
  }

  private var amountField: some View {
    VStack(alignment: .leading, spacing: 10) {
      TextField("Сумма в сомони", text: $input)
        .font(.system(size: 30, weight: .bold, design: .rounded))
        .multilineTextAlignment(.center).keyboardType(.decimalPad)
        .focused($focus, equals: .amount)
        .padding(16).card(Radius.card)
        .accessibilityIdentifier("payment.amount")
      HStack(spacing: 8) {
        ForEach([10, 20, 50, 100], id: \.self) { value in
          Button { input = String(value) } label: {
            Text("\(value) с.").font(.subheadline.weight(.semibold))
              .frame(maxWidth: .infinity).padding(.vertical, 10)
              .background(Ink.raised, in: Capsule())
          }.buttonStyle(PressScaleStyle())
        }
      }
    }
  }

  private var summary: some View {
    VStack(spacing: 8) {
      LabeledContent("На карте", value: money(bank.cardBalance(card)))
      if let limit = bank.dailyLimit {
        LabeledContent("Лимит на сегодня", value: money(max(0, limit - bank.spentToday())))
      }
      if let validation, !account.isEmpty || !input.isEmpty {
        Label(validation, systemImage: "info.circle").font(.footnote)
          .frame(maxWidth: .infinity, alignment: .leading).foregroundStyle(.secondary)
      }
    }
    .font(.subheadline).monospacedDigit()
  }

  /// «931234567» → «93 123 45 67» прямо во время ввода.
  static func groupPhone(_ input: String) -> String {
    let digits = Array(Provider.digits(input).prefix(9))
    var result = ""
    for (index, digit) in digits.enumerated() {
      if [2, 5, 7].contains(index) { result.append(" ") }
      result.append(digit)
    }
    return result
  }

  private func pay() {
    guard validation == nil, !paying, let provider, let amount else { return }
    paying = true
    error = nil
    focus = nil
    Task {
      defer { paying = false }
      guard await authorize("Подтвердите оплату \(money(amount))") else {
        error = "Оплата не подтверждена."
        return
      }
      do {
        let op = try bank.pay(provider, account: account, amount: amount, card: card)
        withAnimation(reduce ? nil : .easeOut(duration: 0.25)) { receipt = op }
      } catch { self.error = error.localizedDescription }
    }
  }
}
