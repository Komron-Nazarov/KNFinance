//
//  Rates.swift
//  KNFinance
//
//  Курсы валют и конвертер (демо-данные).
//

import Charts
import SwiftUI

struct CurrencyRate: Identifiable, Hashable {
  let code: String
  let name: String
  let flag: String
  /// Сколько сомони за 1 единицу валюты (покупка банком / продажа банком).
  let buy: Double
  let sell: Double
  var id: String { code }

  static let tjs = CurrencyRate(code: "TJS", name: "Сомони", flag: "🇹🇯", buy: 1, sell: 1)
  static let all: [CurrencyRate] = [
    CurrencyRate(code: "USD", name: "Доллар США", flag: "🇺🇸", buy: 10.88, sell: 11.02),
    CurrencyRate(code: "EUR", name: "Евро", flag: "🇪🇺", buy: 11.78, sell: 12.01),
    CurrencyRate(code: "RUB", name: "Российский рубль", flag: "🇷🇺", buy: 0.1150, sell: 0.1215),
    CurrencyRate(code: "CNY", name: "Юань", flag: "🇨🇳", buy: 1.49, sell: 1.56),
  ]

  /// Детерминированная история курса за 14 дней для мини-графика.
  var trend: [Double] {
    var seed = UInt64(code.unicodeScalars.reduce(7) { $0 &* 31 &+ UInt64($1.value) })
    var value = sell
    var points: [Double] = []
    for _ in 0..<14 {
      seed = seed &* 6364136223846793005 &+ 1442695040888963407
      let step = (Double(seed >> 33) / Double(UInt32.max) - 0.5) * sell * 0.012
      value -= step
      points.append(value)
    }
    return points.reversed()
  }

  /// Конвертация через сомони: банк покупает исходную валюту и продаёт целевую.
  static func convert(_ amount: Double, from: CurrencyRate, to: CurrencyRate) -> Double {
    guard from != to else { return amount }
    return amount * from.buy / to.sell
  }
}

struct RatesView: View {
  @State private var from = CurrencyRate.all[0]
  @State private var to = CurrencyRate.tjs
  @State private var input = "100"
  @Environment(\.accessibilityReduceMotion) private var reduce

  private var options: [CurrencyRate] { [.tjs] + CurrencyRate.all }
  private var amount: Double { Double(input.replacingOccurrences(of: ",", with: ".")) ?? 0 }
  private var result: Double { CurrencyRate.convert(amount, from: from, to: to) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        converter.bankEntrance()
        Text("Курсы KNFinance").font(.title3.bold())
        VStack(spacing: 0) {
          ForEach(Array(CurrencyRate.all.enumerated()), id: \.element.id) { index, rate in
            row(rate)
            if index < CurrencyRate.all.count - 1 { Divider().padding(.leading, 60) }
          }
        }
        .background(Ink.surface, in: .rect(cornerRadius: 20, style: .continuous))
        .bankEntrance(delay: 0.08)
        Text("Демонстрационные курсы для показа интерфейса. Не являются офертой.")
          .font(.footnote).foregroundStyle(.secondary)
      }.padding(20).padding(.bottom, 56)
    }
    .background(Ink.background)
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Курсы валют")
  }

  private var converter: some View {
    VStack(spacing: 12) {
      HStack {
        currencyMenu($from)
        TextField("0", text: $input)
          .font(.system(size: 28, weight: .bold, design: .rounded))
          .multilineTextAlignment(.trailing).keyboardType(.decimalPad)
          .accessibilityIdentifier("rates.amount")
      }
      ZStack {
        Divider()
        Button {
          withAnimation(reduce ? nil : .spring(duration: 0.35)) {
            let previous = from
            from = to
            to = previous
          }
        } label: {
          Image(systemName: "arrow.up.arrow.down").font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white).frame(width: 36, height: 36)
            .background(Ink.red, in: Circle())
        }
        .accessibilityLabel("Поменять валюты")
      }
      HStack {
        currencyMenu($to)
        Spacer()
        Text(result, format: .number.precision(.fractionLength(2)).locale(Locale(identifier: "ru_RU")))
          .font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit()
          .contentTransition(.numericText(value: result))
          .animation(reduce ? nil : .snappy, value: result)
          .accessibilityIdentifier("rates.result")
      }
    }
    .padding(18)
    .background(Ink.surface, in: .rect(cornerRadius: 22, style: .continuous))
  }

  private func currencyMenu(_ selection: Binding<CurrencyRate>) -> some View {
    Menu {
      ForEach(options) { rate in
        Button("\(rate.flag) \(rate.code) · \(rate.name)") { selection.wrappedValue = rate }
      }
    } label: {
      HStack(spacing: 6) {
        Text(selection.wrappedValue.flag).font(.title3)
        Text(selection.wrappedValue.code).font(.headline)
        Image(systemName: "chevron.down").font(.caption.weight(.bold)).foregroundStyle(.secondary)
      }
      .padding(.horizontal, 12).padding(.vertical, 8)
      .background(Ink.background, in: Capsule())
    }
    .buttonStyle(.plain)
  }

  private func row(_ rate: CurrencyRate) -> some View {
    let trend = rate.trend
    let up = (trend.last ?? 0) >= (trend.first ?? 0)
    return HStack(spacing: 12) {
      Text(rate.flag).font(.title2).frame(width: 36)
      VStack(alignment: .leading, spacing: 2) {
        Text(rate.code).font(.headline)
        Text(rate.name).font(.caption).foregroundStyle(.secondary).lineLimit(1)
      }
      Spacer(minLength: 6)
      Chart(Array(trend.enumerated()), id: \.offset) { point in
        LineMark(x: .value("День", point.offset), y: .value("Курс", point.element))
          .interpolationMethod(.catmullRom)
          .foregroundStyle(up ? Color.green : Ink.red)
      }
      .chartXAxis(.hidden).chartYAxis(.hidden)
      .chartYScale(domain: (trend.min() ?? 0)...(trend.max() ?? 1))
      .frame(width: 64, height: 26)
      .accessibilityHidden(true)
      VStack(alignment: .trailing, spacing: 2) {
        Text(rate.buy, format: .number.precision(.fractionLength(rate.buy < 1 ? 4 : 2)))
          .font(.subheadline.weight(.semibold)).monospacedDigit()
        Text(rate.sell, format: .number.precision(.fractionLength(rate.sell < 1 ? 4 : 2)))
          .font(.caption).foregroundStyle(.secondary).monospacedDigit()
      }
      .frame(minWidth: 62, alignment: .trailing)
    }
    .padding(.horizontal, 14).padding(.vertical, 10)
    .accessibilityElement(children: .combine)
  }
}
