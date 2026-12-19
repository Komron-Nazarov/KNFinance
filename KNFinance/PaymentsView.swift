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
        Text("Шаблоны").font(.title3.bold())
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
          }.padding(.horizontal, 20)
        }
        .scrollIndicators(.hidden).padding(.horizontal, -20)
      }

      Text("Оплата услуг").font(.title3.bold())
      Button { open(PaymentDraft()) } label: { topUpBanner }
        .buttonStyle(PressScaleStyle())
        .accessibilityIdentifier("payments.topup")

      LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
        ForEach(PaymentGroup.allCases.filter { $0 != .mobile }) { group in
          NavigationLink {
            ProviderList(group: group, open: open).bankEntrance()
          } label: {
            GroupTile(group: group)
          }.buttonStyle(PressScaleStyle())
        }
      }
    }
  }

  private var topUpBanner: some View {
    HStack(spacing: 14) {
      Image(systemName: "iphone.gen3.radiowaves.left.and.right")
        .font(.system(size: 22, weight: .semibold))
        .frame(width: 48, height: 48)
        .background(.white.opacity(0.16), in: .rect(cornerRadius: 14, style: .continuous))
      VStack(alignment: .leading, spacing: 3) {
        Text("Пополнить телефон").font(.headline)
        Text("Tcell, MegaFon, Babilon-Mobile, ZET-Mobile").font(.caption).opacity(0.8)
          .lineLimit(1).minimumScaleFactor(0.8)
      }
      Spacer(minLength: 4)
      Text("0%").font(.caption.weight(.bold))
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background(.white.opacity(0.18), in: Capsule())
    }
    .foregroundStyle(.white)
    .padding(16)
    .background {
      LinearGradient(
        colors: [Color(red: 0.36, green: 0.16, blue: 0.70), Color(red: 0.62, green: 0.22, blue: 0.80)],
        startPoint: .leading, endPoint: .trailing)
    }
    .clipShape(.rect(cornerRadius: 20, style: .continuous))
  }
}

private struct TemplateChip: View {
  let template: PaymentTemplate
  var body: some View {
    let tint = template.provider?.tint ?? Ink.red
    VStack(alignment: .leading, spacing: 10) {
      Image(systemName: template.provider?.symbol ?? "doc.text")
        .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
        .frame(width: 34, height: 34)
        .background(tint.gradient, in: Circle())
      VStack(alignment: .leading, spacing: 2) {
        Text(template.name).font(.subheadline.weight(.semibold)).lineLimit(1)
        Text(money(template.amount)).font(.caption).foregroundStyle(.secondary).monospacedDigit()
      }
    }
    .padding(12).frame(width: 128, alignment: .leading)
    .background(Ink.surface, in: .rect(cornerRadius: 18, style: .continuous))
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

private struct GroupTile: View {
  let group: PaymentGroup
  var body: some View {
    HStack(spacing: 10) {
      Image(systemName: group.symbol).font(.system(size: 16, weight: .semibold))
        .foregroundStyle(Ink.red)
        .frame(width: 38, height: 38)
        .background(Ink.red.opacity(0.12), in: Circle())
      VStack(alignment: .leading, spacing: 2) {
        Text(group.shortTitle).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
        Text(providersCount(Provider.all.filter { $0.group == group }.count))
          .font(.caption2).foregroundStyle(.secondary)
      }
      Spacer(minLength: 0)
    }
    .padding(12)
    .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
    .background(Ink.surface, in: .rect(cornerRadius: 18, style: .continuous))
  }
}

/// Список поставщиков одной группы.
struct ProviderList: View {
  let group: PaymentGroup
  let open: (PaymentDraft) -> Void

  var body: some View {
    List {
      ForEach(Provider.all.filter { $0.group == group }) { provider in
        Button { open(PaymentDraft(provider: provider)) } label: {
          HStack(spacing: 12) {
            ProviderBadge(provider: provider, size: 40)
            VStack(alignment: .leading, spacing: 2) {
              Text(provider.name).font(.headline)
              Text("Без комиссии · " + provider.fieldTitle.lowercased())
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
          }.contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Ink.surface)
      }
    }
    .scrollContentBackground(.hidden).background(Ink.background)
    .navigationTitle(group.title)
  }
}

struct ProviderBadge: View {
  let provider: Provider
  var size: CGFloat = 44
  var body: some View {
    Image(systemName: provider.symbol)
      .font(.system(size: size * 0.4, weight: .semibold)).foregroundStyle(.white)
      .frame(width: size, height: size)
      .background(provider.tint.gradient, in: .rect(cornerRadius: size * 0.3, style: .continuous))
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
    if amount > bank.balance { return "Недостаточно средств." }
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
                .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 14)
                .background(Ink.surface, in: .rect(cornerRadius: 14))
            }
            .buttonStyle(PressScaleStyle()).disabled(saved)
            .sensoryFeedback(.success, trigger: saved)
          } else {
            header
            accountField
            amountField
            summary
            if let error { Label(error, systemImage: "exclamationmark.circle").foregroundStyle(Ink.red) }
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
        }.padding(22)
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
          .background(Ink.surface, in: .rect(cornerRadius: 16, style: .continuous))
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
          Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            .transition(.scale.combined(with: .opacity))
        }
      }
      .padding(16).background(Ink.surface, in: .rect(cornerRadius: 16, style: .continuous))
      .animation(reduce ? nil : .spring(duration: 0.3), value: normalized != nil)
    }
  }

  private var amountField: some View {
    VStack(alignment: .leading, spacing: 10) {
      TextField("Сумма в сомони", text: $input)
        .font(.system(size: 30, weight: .bold, design: .rounded))
        .multilineTextAlignment(.center).keyboardType(.decimalPad)
        .focused($focus, equals: .amount)
        .padding(16).background(Ink.surface, in: .rect(cornerRadius: 16, style: .continuous))
        .accessibilityIdentifier("payment.amount")
      HStack(spacing: 8) {
        ForEach([10, 20, 50, 100], id: \.self) { value in
          Button { input = String(value) } label: {
            Text("\(value) с.").font(.subheadline.weight(.semibold))
              .frame(maxWidth: .infinity).padding(.vertical, 10)
              .background(Ink.surface, in: Capsule())
          }.buttonStyle(PressScaleStyle())
        }
      }
    }
  }

  private var summary: some View {
    VStack(spacing: 8) {
      LabeledContent("Доступно", value: money(bank.balance))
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
        let op = try bank.pay(provider, account: account, amount: amount)
        withAnimation(reduce ? nil : .easeOut(duration: 0.25)) { receipt = op }
      } catch { self.error = error.localizedDescription }
    }
  }
}
