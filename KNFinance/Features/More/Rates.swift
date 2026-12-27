//
//  Rates.swift
//  KNFinance
//
//  Курсы валют с автообновлением, точные флаги стран и конвертер.
//

import Charts
import SwiftUI

/// Флаг страны валюты по официальным пропорциям и цветам,
/// в аккуратной рамке со скруглением и лёгким шёлковым бликом.
struct CurrencyFlag: View {
  let code: String
  /// Высота флага; ширина 3:2.
  var size: CGFloat = 26

  private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: size * 0.16, style: .continuous) }

  var body: some View {
    Canvas { context, canvas in
      FlagArt.draw(code, in: &context, size: canvas)
    }
    .overlay(LinearGradient(colors: [.white.opacity(0.22), .clear, .black.opacity(0.12)],
                            startPoint: .topLeading, endPoint: .bottomTrailing))
    .frame(width: size * 1.5, height: size)
    .clipShape(shape)
    .overlay(shape.strokeBorder(.black.opacity(0.12), lineWidth: 0.5))
    .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    .accessibilityHidden(true)
  }
}

private enum FlagArt {
  static func hex(_ value: UInt32) -> Color {
    Color(red: Double((value >> 16) & 0xFF) / 255,
          green: Double((value >> 8) & 0xFF) / 255,
          blue: Double(value & 0xFF) / 255)
  }

  /// Пятиконечная звезда с центром `center`, одним лучом в направлении `angle`.
  static func star(_ center: CGPoint, radius: CGFloat, angle: Double = -.pi / 2) -> Path {
    var path = Path()
    for index in 0..<10 {
      let r = index.isMultiple(of: 2) ? radius : radius * 0.382
      let a = angle + Double(index) * .pi / 5
      let point = CGPoint(x: center.x + cos(a) * r, y: center.y + sin(a) * r)
      index == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    return path
  }

  static func stripes(_ colors: [Color], weights: [CGFloat]? = nil,
                      in context: inout GraphicsContext, size: CGSize) {
    let weights = weights ?? Array(repeating: 1, count: colors.count)
    let total = weights.reduce(0, +)
    var y: CGFloat = 0
    for (color, weight) in zip(colors, weights) {
      let height = size.height * weight / total
      context.fill(Path(CGRect(x: 0, y: y, width: size.width, height: height + 0.5)), with: .color(color))
      y += height
    }
  }

  static func draw(_ code: String, in context: inout GraphicsContext, size: CGSize) {
    let w = size.width, h = size.height
    switch code {
    case "USD":
      // 13 полос, кантон 2/5 ширины и 7/13 высоты, 50 звёзд рядами 6 и 5.
      let red = hex(0xB22234), blue = hex(0x3C3B6E)
      stripes((0..<13).map { $0.isMultiple(of: 2) ? red : .white }, in: &context, size: size)
      let canton = CGRect(x: 0, y: 0, width: w * 0.4, height: h * 7 / 13)
      context.fill(Path(canton), with: .color(blue))
      let dx = canton.width / 12, dy = canton.height / 10
      for row in 0..<9 {
        let count = row.isMultiple(of: 2) ? 6 : 5
        for column in 0..<count {
          let x = dx * (row.isMultiple(of: 2) ? CGFloat(column * 2 + 1) : CGFloat(column * 2 + 2))
          let y = dy * CGFloat(row + 1)
          context.fill(star(CGPoint(x: x, y: y), radius: dy * 0.62), with: .color(.white))
        }
      }
    case "EUR":
      // 12 золотых звёзд по кругу радиусом 1/3 высоты.
      context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(hex(0x003399)))
      let center = CGPoint(x: w / 2, y: h / 2)
      for index in 0..<12 {
        let a = Double(index) / 12 * 2 * .pi - .pi / 2
        let point = CGPoint(x: center.x + cos(a) * h / 3, y: center.y + sin(a) * h / 3)
        context.fill(star(point, radius: h / 18), with: .color(hex(0xFFCC00)))
      }
    case "RUB":
      stripes([.white, hex(0x0039A6), hex(0xD52B1E)], in: &context, size: size)
    case "CNY":
      // Сетка 30×20: большая звезда в (5;5), малые смотрят на неё.
      context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(hex(0xEE1C25)))
      let unit = h / 20, yellow = hex(0xFFFF00)
      let big = CGPoint(x: unit * 5, y: unit * 5)
      context.fill(star(big, radius: unit * 3), with: .color(yellow))
      for (x, y) in [(10.0, 2.0), (12.0, 4.0), (12.0, 7.0), (10.0, 9.0)] {
        let point = CGPoint(x: unit * x, y: unit * y)
        let toward = atan2(big.y - point.y, big.x - point.x)
        context.fill(star(point, radius: unit, angle: toward), with: .color(yellow))
      }
    case "TJS":
      // Полосы 2:3:2, корона и дуга из семи звёзд.
      stripes([hex(0xCC0000), .white, hex(0x006600)], weights: [2, 3, 2], in: &context, size: size)
      let gold = hex(0xF8C300)
      let cx = w / 2, base = h * 0.585, cw = h * 0.26
      var crown = Path()
      crown.move(to: CGPoint(x: cx - cw / 2, y: base))
      crown.addLine(to: CGPoint(x: cx + cw / 2, y: base))
      crown.addLine(to: CGPoint(x: cx + cw / 2, y: base - h * 0.06))
      crown.addLine(to: CGPoint(x: cx + cw * 0.25, y: base - h * 0.035))
      crown.addLine(to: CGPoint(x: cx, y: base - h * 0.105))
      crown.addLine(to: CGPoint(x: cx - cw * 0.25, y: base - h * 0.035))
      crown.addLine(to: CGPoint(x: cx - cw / 2, y: base - h * 0.06))
      crown.closeSubpath()
      context.fill(crown, with: .color(gold))
      let arcCenter = CGPoint(x: cx, y: h * 0.58), radius = h * 0.2
      for index in 0..<7 {
        let a = -.pi / 2 + (Double(index) - 3) * 0.42
        let point = CGPoint(x: arcCenter.x + cos(a) * radius, y: arcCenter.y + sin(a) * radius)
        context.fill(star(point, radius: h * 0.034), with: .color(gold))
      }
    default:
      context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color.gray.opacity(0.3)))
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
  private var parsed: Int64? { LedgerEntry.parseAmount(input) }
  private var amount: Decimal { Decimal(parsed ?? 0) / 100 }
  private var result: Decimal { CurrencyRate.convert(amount, from: rate(fromCode), to: rate(toCode)) }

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
            row(rate).depthScroll()
            if index < store.rates.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 65) }
          }
        }
        .card(Radius.panel)
        .bankEntrance(delay: 0.08)
        Text("Покупка и продажа банком, сомони за единицу валюты. Курс обновляется автоматически, пока экран открыт и при возвращении в приложение.")
          .font(.footnote).foregroundStyle(Ink.secondary)
        Link("Rates By Exchange Rate API", destination: RatesStore.sourcePage)
          .font(.footnote.weight(.medium)).underline()
          .frame(minHeight: 44).contentShape(Rectangle())
      }.padding(Space.screen).padding(.bottom, Space.belowBar)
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
      .font(.caption2).foregroundStyle(Ink.secondary)
    }
  }

  private var converter: some View {
    VStack(spacing: 14) {
      HStack {
        currencyMenu($fromCode)
        TextField("0", text: $input)
          .font(.system(.title, design: .rounded, weight: .semibold))
          .multilineTextAlignment(.trailing).keyboardType(.decimalPad)
          .accessibilityLabel("Сумма в валюте \(fromCode)")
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
            .foregroundStyle(Color.primary).frame(width: 38, height: 38)
            .background(Ink.raised, in: Circle())
            .overlay(Circle().strokeBorder(Ink.hairline, lineWidth: 0.75))
        }
        .accessibilityLabel("Поменять валюты")
      }
      HStack {
        currencyMenu($toCode)
        Spacer()
        Text(result, format: .number.precision(.fractionLength(2)).locale(Locale(identifier: "ru_RU")))
          .font(.system(.title, design: .rounded, weight: .semibold)).monospacedDigit()
          .contentTransition(.numericText(value: NSDecimalNumber(decimal: result).doubleValue))
          .animation(reduce ? nil : .snappy, value: result)
          .accessibilityIdentifier("rates.result")
      }
      if parsed == nil && !input.isEmpty {
        Text("Введите сумму больше нуля, до двух цифр после запятой.")
          .font(.footnote).foregroundStyle(Ink.warning)
          .frame(maxWidth: .infinity, alignment: .leading)
      }
    }
    .padding(18)
    .card(Radius.hero)
  }

  private func currencyMenu(_ selection: Binding<String>) -> some View {
    Menu {
      ForEach(options) { rate in
        Button("\(rate.code) · \(rate.name)") { selection.wrappedValue = rate.code }
      }
    } label: {
      HStack(spacing: 8) {
        CurrencyFlag(code: selection.wrappedValue, size: 18)
        Text(selection.wrappedValue).font(.headline)
        Image(systemName: "chevron.down").font(.caption2.weight(.bold)).foregroundStyle(Ink.secondary).accessibilityHidden(true)
      }
      .padding(.leading, 6).padding(.trailing, 12).padding(.vertical, 6)
      .background(Ink.raised, in: Capsule())
    }
    .buttonStyle(.plain)
  }

  private func row(_ rate: CurrencyRate) -> some View {
    let points = store.history[rate.code] ?? []
    var change: Double?
    if points.count > 1, let first = points.first, let last = points.last, first > 0 {
      change = (last - first) / first * 100
    }
    return HStack(spacing: 12) {
      CurrencyFlag(code: rate.code)
      VStack(alignment: .leading, spacing: 2) {
        Text(rate.code).font(.headline)
        Text(rate.name).font(.caption).foregroundStyle(Ink.secondary).lineLimit(1)
      }
      Spacer(minLength: 6)
      if points.count > 1 {
        Chart(Array(points.enumerated()), id: \.offset) { point in
          LineMark(x: .value("Время", point.offset), y: .value("Курс", point.element))
            .interpolationMethod(.catmullRom)
            .foregroundStyle((change ?? 0) >= 0 ? Ink.positiveText : Ink.spending)
        }
        .chartXAxis(.hidden).chartYAxis(.hidden)
        .chartYScale(domain: (points.min() ?? 0)...(points.max() ?? 1))
        .frame(width: 54, height: 22)
        .accessibilityHidden(true)
      }
      VStack(alignment: .trailing, spacing: 2) {
        Text(rate.buy, format: .number.precision(.fractionLength(rate.buy < 1 ? 4 : 2)))
          .font(.subheadline.weight(.semibold)).monospacedDigit()
          .contentTransition(.numericText(value: NSDecimalNumber(decimal: rate.buy).doubleValue))
        Text(rate.sell, format: .number.precision(.fractionLength(rate.sell < 1 ? 4 : 2)))
          .font(.caption).foregroundStyle(Ink.secondary).monospacedDigit()
      }
      .frame(minWidth: 64, alignment: .trailing)
    }
    .padding(.horizontal, 14).padding(.vertical, 11)
    .accessibilityElement(children: .combine)
  }
}
