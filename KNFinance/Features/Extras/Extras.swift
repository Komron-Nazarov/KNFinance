//
//  Extras.swift
//  KNFinance
//
//  «Фишки» KNFinance: копилка с округлением, прогноз месяца и деление счёта.
//  Всё работает и в симуляторе, без камеры и датчиков.
//

import SwiftUI

/// Копилка: округление каждой покупки вверх, разница уходит в накопления.
struct PiggyBankView: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let bank: Bank
  @AppStorage("features.roundUpStep") private var step = 1000
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var shown = false

  private var spending: [Operation] {
    bank.history.filter { $0.sender == bank.profile.rawValue }
  }
  private var total: Int64 { Insights.roundUp(spending, profile: bank.profile, step: Int64(step)) }
  /// Цель копилки для кольца прогресса.
  private let goal: Int64 = 50_000

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        VStack(spacing: 14) {
          ZStack {
            Circle().stroke(Color.primary.opacity(0.08), lineWidth: 10)
            Circle().trim(from: 0, to: shown ? min(1, Double(total) / Double(goal)) : 0)
              .stroke(Ink.signature, style: StrokeStyle(lineWidth: 10, lineCap: .round))
              .rotationEffect(.degrees(-90))
            VStack(spacing: 4) {
              Text(money(total, hidden: hidesAmounts)).font(.system(.title, design: .rounded, weight: .bold))
                .lineLimit(1).minimumScaleFactor(0.5).padding(.horizontal, 18)
                .monospacedDigit().contentTransition(.numericText(value: Double(total)))
                .accessibilityIdentifier("piggy.total")
              Text("из " + money(goal)).font(.caption).foregroundStyle(Ink.secondary)
            }
          }
          .frame(width: 180, height: 180)
          Text("Столько накопилось бы, если округлять вверх каждую покупку, платёж и перевод. Деньги остаются на счёте.")
            .font(.subheadline).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(20).card(Radius.hero)
        .float3D()

        SectionTitle("Округлять до")
        Picker("Округлять до", selection: $step.animation(reduce ? nil : .snappy(duration: 0.25))) {
          Text("1 с.").tag(100)
          Text("5 с.").tag(500)
          Text("10 с.").tag(1000)
        }
        .pickerStyle(.segmented)

        SectionTitle("Последние отчисления")
        VStack(spacing: 0) {
          let items = Array(spending.prefix(6))
          ForEach(Array(items.enumerated()), id: \.element.id) { index, op in
            let rest = op.amount % Int64(step)
            HStack {
              VStack(alignment: .leading, spacing: 2) {
                Text(op.counterparty(bank.profile)).font(.subheadline.weight(.medium)).lineLimit(1)
                Text(money(op.amount, hidden: hidesAmounts)).font(.caption).foregroundStyle(Ink.secondary).monospacedDigit()
              }
              Spacer()
              Text((hidesAmounts ? "" : "+") + money(rest == 0 ? 0 : Int64(step) - rest, hidden: hidesAmounts))
                .font(.subheadline.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.positiveText)
                .contentTransition(.numericText())
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            if index < items.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 16) }
          }
          if items.isEmpty {
            Text("Пока нет покупок").font(.subheadline).foregroundStyle(Ink.secondary).padding(16)
          }
        }
        .card(Radius.panel)
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .background(Ink.background)
    .navigationTitle("Копилка")
    .onAppear {
      withAnimation(reduce ? nil : .snappy(duration: 0.6).delay(0.1)) { shown = true }
    }
  }
}

/// Прогноз трат до конца месяца при текущем темпе.
struct ForecastCard: View {
  @Environment(\.hidesAmounts) private var hidesAmounts
  let bank: Bank
  var now: Date = .now

  var body: some View {
    let forecast = Insights.forecast(bank.history, profile: bank.profile, now: now)
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        MarkBadge(symbol: "chart.line.uptrend.xyaxis", size: 34)
        VStack(alignment: .leading, spacing: 1) {
          Text("Прогноз на месяц").font(.subheadline.weight(.semibold))
          Text("≈ " + money(forecast.perDay, hidden: hidesAmounts) + " в день").font(.caption).foregroundStyle(Ink.secondary)
        }
        Spacer()
        Text(money(forecast.projected, hidden: hidesAmounts)).font(.headline).monospacedDigit()
          .accessibilityIdentifier("forecast.projected")
      }
      GeometryReader { proxy in
        let spentShare = forecast.projected > 0 ? Double(forecast.spent) / Double(forecast.projected) : 0
        ZStack(alignment: .leading) {
          Capsule().fill(Color.primary.opacity(0.07))
          Capsule().fill(Ink.spending.opacity(0.25)).frame(width: proxy.size.width * forecast.progress)
          Capsule().fill(Ink.spending).frame(width: proxy.size.width * min(1, spentShare) * forecast.progress)
        }
      }
      .frame(height: 6)
      Text("Потрачено " + money(forecast.spent, hidden: hidesAmounts) + " · прошло \(Int(forecast.progress * 100))% месяца")
        .font(.caption).foregroundStyle(Ink.secondary)
    }
    .padding(16).card(Radius.panel)
    .accessibilityElement(children: .combine)
  }
}

/// Делим счёт в кафе: каждому своя доля и QR-код для перевода.
struct SplitBillView: View {
  let bank: Bank
  @State private var input = "360"
  @State private var people = 3
  @State private var selected = 0
  @Environment(\.accessibilityReduceMotion) private var reduce

  private var total: Int64 { LedgerEntry.parseAmount(input) ?? 0 }
  private var shares: [Int64] { Insights.split(total, people: people) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        SectionTitle("Сумма счёта")
        AmountField(text: $input, label: "Сумма счёта в сомони", identifier: "split.amount")

        SectionTitle("Сколько человек")
        HStack(spacing: 8) {
          ForEach(2...6, id: \.self) { count in
            let chosen = people == count
            Button {
              withAnimation(reduce ? nil : .snappy(duration: 0.22)) {
                people = count
                selected = min(selected, count - 1)
              }
            } label: {
              Text("\(count)").font(.headline)
                .frame(maxWidth: .infinity).frame(height: 44)
                .foregroundStyle(chosen ? .white : .primary)
                .background(chosen ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Ink.raised),
                            in: .rect(cornerRadius: Radius.small, style: .continuous))
            }
            .buttonStyle(PressScaleStyle())
            .accessibilityAddTraits(chosen ? .isSelected : [])
          }
        }
        .sensoryFeedback(.selection, trigger: people)

        if shares.isEmpty {
          Text("Введите сумму, чтобы разделить счёт.").font(.footnote).foregroundStyle(Ink.secondary)
        } else {
          SectionTitle("Доли")
          ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
              ForEach(Array(shares.enumerated()), id: \.offset) { index, share in
                let chosen = selected == index
                Button {
                  withAnimation(reduce ? nil : .snappy(duration: 0.22)) { selected = index }
                } label: {
                  VStack(alignment: .leading, spacing: 4) {
                    Text(index == 0 ? "Вы" : "Гость \(index)").font(.caption).foregroundStyle(Ink.secondary)
                    Text(money(share)).font(.subheadline.weight(.semibold)).monospacedDigit()
                  }
                  .padding(.horizontal, 14).padding(.vertical, 10)
                  .background(Ink.surface, in: .rect(cornerRadius: Radius.small, style: .continuous))
                  .overlay(RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                    .strokeBorder(chosen ? Ink.red : Ink.hairline, lineWidth: chosen ? 1.5 : 0.75))
                }
                .buttonStyle(PressScaleStyle())
              }
            }
          }
          if selected > 0, let image = PaymentQR(recipient: bank.profile, amount: shares[selected]).image() {
            VStack(spacing: 12) {
              Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
                .frame(width: 200, height: 200).padding(12)
                .background(.white, in: .rect(cornerRadius: Radius.card, style: .continuous))
                .id(shares[selected])
                .transition(.blurReplace)
                .accessibilityLabel("QR-код на \(money(shares[selected]))")
              Text("Гость \(selected) сканирует код и переводит свою долю вам")
                .font(.footnote).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
              ShareLink(item: Image(uiImage: image),
                        preview: SharePreview("Доля \(money(shares[selected]))", image: Image(uiImage: image))) {
                Text("Отправить гостю").primaryAction()
              }
              .buttonStyle(PressScaleStyle())
            }
            .frame(maxWidth: .infinity).padding(18).card(Radius.panel)
          } else {
            Text("Выберите долю гостя, чтобы показать ему QR-код.")
              .font(.footnote).foregroundStyle(Ink.secondary)
          }
        }
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .background(Ink.background)
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Разделить счёт")
    .onAppear { selected = 1 }
  }
}
