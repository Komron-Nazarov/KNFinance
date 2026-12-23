//
//  OwnTransfer.swift
//  KNFinance
//
//  Выбор карты списания и переводы между своими картами.
//

import SwiftUI

extension CardKind {
  /// Отделка мини-карты в цвет настоящей карты.
  var finish: LinearGradient {
    switch self {
    case .wallet:
      LinearGradient(colors: [Color(white: 0.30), Color(white: 0.08)],
                     startPoint: .topLeading, endPoint: .bottomTrailing)
    case .physical:
      LinearGradient(colors: [Color(red: 0.93, green: 0.06, blue: 0.20), Color(red: 0.42, green: 0, blue: 0.07)],
                     startPoint: .topLeading, endPoint: .bottomTrailing)
    case .premium:
      LinearGradient(colors: [Color(red: 0.93, green: 0.80, blue: 0.55), Color(red: 0.55, green: 0.40, blue: 0.18)],
                     startPoint: .topLeading, endPoint: .bottomTrailing)
    }
  }
}

/// Мини-карта: силуэт карты с монограммой и последними цифрами.
struct MiniCard: View {
  let card: CardKind
  let digits: String
  var width: CGFloat = 46
  var locked = false

  var body: some View {
    RoundedRectangle(cornerRadius: width * 0.13, style: .continuous)
      .fill(card.finish)
      .overlay(alignment: .topLeading) {
        Color.white.opacity(0.9)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: width * 0.28, height: width * 0.28)
          .padding(width * 0.08)
      }
      .overlay(alignment: .bottomTrailing) {
        Text(digits).font(.system(size: width * 0.17, weight: .semibold, design: .monospaced))
          .foregroundStyle(.white.opacity(0.85)).padding(width * 0.07)
      }
      .overlay {
        RoundedRectangle(cornerRadius: width * 0.13, style: .continuous)
          .strokeBorder(.white.opacity(0.22), lineWidth: 0.5)
      }
      .overlay {
        if locked {
          Image(systemName: "lock.fill").font(.system(size: width * 0.26)).foregroundStyle(.white)
        }
      }
      .saturation(locked ? 0 : 1)
      .frame(width: width, height: width * 0.63)
      .shadow(color: .black.opacity(0.18), radius: 4, y: 2)
      .accessibilityHidden(true)
  }
}

/// «Списать с»: горизонтальный выбор карты с остатками.
struct CardSourcePicker: View {
  let bank: Bank
  @Binding var selection: CardKind
  var title = "Списать с"
  var excluded: CardKind? = nil
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      SectionTitle(title)
      ScrollView(.horizontal) {
        HStack(spacing: 10) {
          ForEach(CardKind.allCases.filter { $0 != excluded }, id: \.self) { card in
            let locked = bank.isLocked(card)
            Button {
              withAnimation(reduce ? nil : .snappy) { selection = card }
            } label: {
              HStack(spacing: 10) {
                MiniCard(card: card, digits: card.digits(bank.profile), locked: locked)
                VStack(alignment: .leading, spacing: 2) {
                  Text(card.name).font(.subheadline.weight(.semibold))
                  Text(locked ? "Заблокирована" : money(bank.cardBalance(card)))
                    .font(.caption).foregroundStyle(.secondary).monospacedDigit()
                }
              }
              .padding(.leading, 10).padding(.trailing, 14).padding(.vertical, 10)
              .background {
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous).fill(Ink.surface)
                  .overlay {
                    RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                      .strokeBorder(selection == card ? Ink.red : Ink.hairline,
                                    lineWidth: selection == card ? 1.5 : 0.5)
                  }
              }
            }
            .buttonStyle(PressScaleStyle())
            .disabled(locked)
            .accessibilityLabel("\(card.name), \(money(bank.cardBalance(card)))")
            .accessibilityAddTraits(selection == card ? .isSelected : [])
          }
        }.padding(.horizontal, Space.screen).padding(.vertical, 2)
      }
      .scrollIndicators(.hidden)
      .padding(.horizontal, -Space.screen)
    }
    .sensoryFeedback(.selection, trigger: selection)
  }
}

/// Перевод между своими картами.
struct OwnTransferView: View {
  let bank: Bank
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var from = CardKind.physical
  @State private var to = CardKind.premium
  @State private var input = ""
  @State private var done: CardMove?
  @State private var error: String?
  @State private var spin = 0.0

  private var amount: Int64? { LedgerEntry.parseAmount(input) }
  private var validation: String? {
    guard from != to else { return "Выберите разные карты." }
    guard let amount else { return input.isEmpty ? nil : "Сумма с точностью до двух знаков." }
    return amount > bank.cardBalance(from) ? "На карте «\(from.name)» недостаточно средств." : nil
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 16) {
          if let done {
            success(done)
          } else {
            route
            HStack(alignment: .firstTextBaseline, spacing: 8) {
              TextField("0", text: $input)
                .font(.system(size: 28, weight: .semibold, design: .rounded))
                .keyboardType(.decimalPad)
                .accessibilityIdentifier("own.amount")
              Text("TJS").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .card(Radius.medium)
            if let message = error ?? validation {
              Text(message).font(.footnote).foregroundStyle(Ink.redText)
            }
            Button(action: confirm) { Text("Перевести").primaryAction() }
              .buttonStyle(PressScaleStyle())
              .disabled(amount == nil || validation != nil)
              .accessibilityIdentifier("own.confirm")
          }
        }
        .padding(Space.screen)
      }
      .background(Ink.background)
      .scrollDismissesKeyboard(.interactively)
      .navigationTitle(done == nil ? "Между своими" : "Готово")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { BankBackButton(title: "Закрыть") { dismiss() } }
      }
    }
  }

  private var route: some View {
    VStack(spacing: 0) {
      side("Откуда", $from)
      ZStack {
        Rectangle().fill(Ink.hairline).frame(height: 0.5)
        Button {
          withAnimation(reduce ? nil : .spring(duration: 0.45, bounce: 0.3)) {
            let previous = from
            from = to
            to = previous
            spin += 180
          }
        } label: {
          Image(systemName: "arrow.up.arrow.down")
            .font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
            .rotationEffect(.degrees(spin))
            .frame(width: 40, height: 40)
            .background(Ink.red.gradient, in: Circle())
            .shadow(color: Ink.red.opacity(0.35), radius: 8, y: 3)
        }
        .accessibilityLabel("Поменять карты местами")
      }
      side("Куда", $to)
    }
    .card(Radius.panel)
  }

  private func side(_ title: String, _ card: Binding<CardKind>) -> some View {
    Menu {
      ForEach(CardKind.allCases, id: \.self) { kind in
        Button("\(kind.name) · \(money(bank.cardBalance(kind)))") { card.wrappedValue = kind }
          .disabled(bank.isLocked(kind))
      }
    } label: {
      HStack(spacing: 14) {
        MiniCard(card: card.wrappedValue, digits: card.wrappedValue.digits(bank.profile), width: 58)
        VStack(alignment: .leading, spacing: 3) {
          Text(title.uppercased()).font(.caption2.weight(.semibold)).tracking(1.4)
            .foregroundStyle(.secondary)
          Text(card.wrappedValue.name).font(.headline)
          Text(money(bank.cardBalance(card.wrappedValue))).font(.subheadline)
            .foregroundStyle(.secondary).monospacedDigit()
            .contentTransition(.numericText())
        }
        Spacer()
        Image(systemName: "chevron.up.chevron.down").font(.caption).foregroundStyle(.secondary)
      }
      .padding(16)
      .contentShape(Rectangle())
    }
    .buttonStyle(.plain)
  }

  private func success(_ move: CardMove) -> some View {
    VStack(spacing: 18) {
      HStack(spacing: -14) {
        MiniCard(card: from, digits: from.digits(bank.profile), width: 84).rotationEffect(.degrees(-8))
        MiniCard(card: to, digits: to.digits(bank.profile), width: 84).rotationEffect(.degrees(8))
      }
      .padding(.top, 20)
      Image(systemName: "checkmark").font(.system(size: 22, weight: .bold)).foregroundStyle(.white)
        .frame(width: 52, height: 52).background(Ink.red.gradient, in: Circle())
        .symbolEffect(.bounce, value: done != nil)
      Text(money(move.amount)).font(.system(.largeTitle, design: .rounded, weight: .bold))
        .monospacedDigit()
      Text("\(from.name) → \(to.name)").font(.headline)
      Text("Деньги уже на карте").foregroundStyle(.secondary)
      Button { dismiss() } label: { Text("Готово").secondaryAction() }
        .buttonStyle(PressScaleStyle()).padding(.top, 8)
    }
    .transition(.blurReplace)
  }

  private func confirm() {
    guard let amount else { return }
    do {
      let move = try bank.move(amount, from: from, to: to)
      withAnimation(reduce ? nil : .snappy(duration: 0.3)) { done = move }
    } catch { self.error = error.localizedDescription }
  }
}
