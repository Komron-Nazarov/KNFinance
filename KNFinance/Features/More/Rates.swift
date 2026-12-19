//
//  Rates.swift
//  KNFinance
//
//  Курсы валют с автообновлением, фирменные флаги и конвертер.
//

import Charts
import SwiftUI

/// Флаг страны валюты, нарисованный в стиле бренда: круг, золотая грань, мягкий блик.
struct CurrencyFlag: View {
  let code: String
  var size: CGFloat = 38

  var body: some View {
    ZStack {
      artwork
      LinearGradient(colors: [.white.opacity(0.28), .clear, .black.opacity(0.18)],
                     startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    .frame(width: size, height: size)
    .clipShape(Circle())
    .overlay(Circle().strokeBorder(
      LinearGradient(colors: [Ink.gold, Ink.gold.opacity(0.25)], startPoint: .top, endPoint: .bottom),
      lineWidth: 1))
    .saturation(0.88)
    .accessibilityHidden(true)
  }

  @ViewBuilder private var artwork: some View {
    switch code {
    case "USD":
      ZStack(alignment: .topLeading) {
        VStack(spacing: 0) {
          ForEach(0..<7, id: \.self) { index in
            (index.isMultiple(of: 2) ? Color(red: 0.70, green: 0.10, blue: 0.16) : Color.white)
          }
        }
        Color(red: 0.13, green: 0.20, blue: 0.40).frame(width: size * 0.5, height: size * 0.5)
          .overlay { stars(count: 6, radius: size * 0.13, star: size * 0.07, color: .white) }
      }
    case "EUR":
      Color(red: 0.0, green: 0.20, blue: 0.55)
        .overlay { stars(count: 12, radius: size * 0.3, star: size * 0.09, color: Color(red: 1, green: 0.84, blue: 0.2)) }
    case "RUB":
      VStack(spacing: 0) {
        Color.white
        Color(red: 0.0, green: 0.22, blue: 0.62)
        Color(red: 0.84, green: 0.10, blue: 0.12)
      }
    case "CNY":
      Color(red: 0.86, green: 0.10, blue: 0.10)
        .overlay(alignment: .topLeading) {
          Image(systemName: "star.fill").font(.system(size: size * 0.3))
            .foregroundStyle(Color(red: 1, green: 0.86, blue: 0.2))
            .padding(.leading, size * 0.16).padding(.top, size * 0.2)
        }
    case "TJS":
      VStack(spacing: 0) {
        Color(red: 0.80, green: 0.08, blue: 0.12).frame(height: size * 0.29)
        Color.white
          .overlay {
            Image(systemName: "crown.fill").font(.system(size: size * 0.22))
              .foregroundStyle(Color(red: 0.86, green: 0.66, blue: 0.20))
          }
        Color(red: 0.0, green: 0.45, blue: 0.22).frame(height: size * 0.29)
      }
    default:
      Ink.raised.overlay { Text(code.prefix(1)).font(.system(size: size * 0.4, weight: .bold)) }
    }
  }

  private func stars(count: Int, radius: CGFloat, star: CGFloat, color: Color) -> some View {
    ZStack {
      ForEach(0..<count, id: \.self) { index in
        let angle = Double(index) / Double(count) * 2 * .pi
        Image(systemName: "star.fill").font(.system(size: star)).foregroundStyle(color)
          .offset(x: cos(angle) * radius, y: sin(angle) * radius)
      }
    }
  }
}

struct RatesView: View {
  @State private var store = RatesStore.shared
  @State private var fromCode = "USD"
  @State private var toCode = "TJS"
  @State private var input = "100"
  @State private var spin = 0.0
  @Environment(\.accessibilityReduceMotion) private var reduce

  private var options: [CurrencyRate] { [.tjs] + store.rates }
  private func rate(_ code: String) -> CurrencyRate { options.first { $0.code == code } ?? .tjs }
  private var amount: Double { Double(input.replacingOccurrences(of: ",", with: ".")) ?? 0 }
  private var result: Double { CurrencyRate.convert(amount, from: rate(fromCode), to: rate(toCode)) }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        converter.bankEntrance()
        HStack {
          SectionTitle("Курсы KNFinance")
          Spacer()
          status
        }
        VStack(spacing: 0) {
          ForEach(Array(store.rates.enumerated()), id: \.element.id) { index, rate in
            row(rate)
            if index < store.rates.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 66) }
          }
        }
        .card(22)
        .bankEntrance(delay: 0.08)
        Text("Покупка и продажа банком, сомони за единицу валюты. Курс обновляется автоматически, пока экран открыт и при возвращении в приложение.")
          .font(.footnote).foregroundStyle(.secondary)
      }.padding(20).padding(.bottom, 56)
    }
    .background(Ink.background)
    .scrollDismissesKeyboard(.interactively)
    .navigationTitle("Курсы валют")
    .refreshable { await store.refresh(force: true) }
    .task {
      // Обновляем сразу и затем по таймеру, пока экран на виду.
      while !Task.isCancelled {
        await store.refresh()
        try? await Task.sleep(for: .seconds(RatesStore.refreshInterval))
      }
    }
  }

  private var status: some View {
    HStack(spacing: 6) {
      Circle().fill(store.source == .live ? Ink.positive : Color.secondary).frame(width: 6, height: 6)
      Group {
        if store.loading {
          Text("Обновляем…")
        } else if let updated = store.updatedAt {
          Text("Обновлено " + updated.formatted(.dateTime.hour().minute().locale(Locale(identifier: "ru_RU"))))
        } else {
          Text("Нет связи")
        }
      }
      .font(.caption2).foregroundStyle(.secondary)
    }
  }

  private var converter: some View {
    VStack(spacing: 14) {
      HStack {
        currencyMenu($fromCode)
        TextField("0", text: $input)
          .font(.system(size: 30, weight: .semibold, design: .rounded))
          .multilineTextAlignment(.trailing).keyboardType(.decimalPad)
          .accessibilityIdentifier("rates.amount")
      }
      ZStack {
        Rectangle().fill(Ink.hairline).frame(height: 0.5)
        Button {
          withAnimation(reduce ? nil : .spring(duration: 0.45, bounce: 0.3)) {
            let previous = fromCode
            fromCode = toCode
            toCode = previous
            spin += 180
          }
        } label: {
          Image(systemName: "arrow.up.arrow.down").font(.system(size: 14, weight: .bold))
            .rotationEffect(.degrees(spin))
            .foregroundStyle(.white).frame(width: 38, height: 38)
            .background(Ink.red.gradient, in: Circle())
            .shadow(color: Ink.red.opacity(0.35), radius: 8, y: 3)
        }
        .accessibilityLabel("Поменять валюты")
      }
      HStack {
        currencyMenu($toCode)
        Spacer()
        Text(result, format: .number.precision(.fractionLength(2)).locale(Locale(identifier: "ru_RU")))
          .font(.system(size: 30, weight: .semibold, design: .rounded)).monospacedDigit()
          .contentTransition(.numericText(value: result))
          .animation(reduce ? nil : .snappy, value: result)
          .accessibilityIdentifier("rates.result")
      }
    }
    .padding(18)
    .card(26)
  }

  private func currencyMenu(_ selection: Binding<String>) -> some View {
    Menu {
      ForEach(options) { rate in
        Button("\(rate.code) · \(rate.name)") { selection.wrappedValue = rate.code }
      }
    } label: {
      HStack(spacing: 8) {
        CurrencyFlag(code: selection.wrappedValue, size: 26)
        Text(selection.wrappedValue).font(.headline)
        Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
      }
      .padding(.leading, 6).padding(.trailing, 12).padding(.vertical, 6)
      .background(Ink.raised, in: Capsule())
    }
    .buttonStyle(.plain)
  }

  private func row(_ rate: CurrencyRate) -> some View {
    let points = store.history[rate.code] ?? []
    let change = points.count > 1 ? (points.last! - points.first!) / points.first! * 100 : nil
    return HStack(spacing: 12) {
      CurrencyFlag(code: rate.code)
      VStack(alignment: .leading, spacing: 2) {
        Text(rate.code).font(.headline)
        Text(rate.name).font(.caption).foregroundStyle(.secondary).lineLimit(1)
      }
      Spacer(minLength: 6)
      if points.count > 1 {
        Chart(Array(points.enumerated()), id: \.offset) { point in
          LineMark(x: .value("Время", point.offset), y: .value("Курс", point.element))
            .interpolationMethod(.catmullRom)
            .foregroundStyle((change ?? 0) >= 0 ? Ink.positive : Ink.red)
        }
        .chartXAxis(.hidden).chartYAxis(.hidden)
        .chartYScale(domain: (points.min() ?? 0)...(points.max() ?? 1))
        .frame(width: 54, height: 22)
        .accessibilityHidden(true)
      }
      VStack(alignment: .trailing, spacing: 2) {
        Text(rate.buy, format: .number.precision(.fractionLength(rate.buy < 1 ? 4 : 2)))
          .font(.subheadline.weight(.semibold)).monospacedDigit()
          .contentTransition(.numericText(value: rate.buy))
        Text(rate.sell, format: .number.precision(.fractionLength(rate.sell < 1 ? 4 : 2)))
          .font(.caption).foregroundStyle(.secondary).monospacedDigit()
      }
      .frame(minWidth: 64, alignment: .trailing)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
    .accessibilityElement(children: .combine)
  }
}
