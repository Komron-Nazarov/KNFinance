import SwiftUI

struct CardFace: View {
  let kind: CardKind
  let digits: String
  let locked: Bool
  let reflection: CGFloat
  @Environment(\.colorScheme) private var scheme

  private let gold = Color(red: 0.90, green: 0.76, blue: 0.49)
  private var darkWallet: Bool { scheme == .dark }
  private var ink: Color {
    switch kind {
    case .wallet: darkWallet ? .white : Color(white: 0.13)
    case .physical: .white
    case .premium: Color(red: 0.19, green: 0.13, blue: 0.07)
    }
  }

  var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let height = geometry.size.height
      ZStack {
        artwork
        switch kind {
        case .wallet:
          mark(
            min(width * 0.23, height * 0.50),
            colors: darkWallet ? [.gray, .white, .gray] : [.black, .gray, .black]
          )
          .position(x: width * 0.77, y: height * 0.52)
        case .physical:
          mark(44, colors: [.white, Color(white: 0.77), .white])
            .position(x: 40, y: height * 0.54)
        case .premium:
          let diameter = min(height * 0.47, width * 0.27)
          Circle().fill(
            LinearGradient(
              colors: [Color(white: 0.25), Color(white: 0.055)], startPoint: .topLeading,
              endPoint: .bottomTrailing)
          )
          .overlay(Circle().strokeBorder(gold, lineWidth: 1.5))
          .overlay(mark(diameter * 0.73, colors: [gold, .white, gold]))
          .frame(width: diameter, height: diameter)
        }
        VStack {
          HStack {
            Text("KN FINANCE").font(.system(size: 10, weight: .bold)).tracking(2)
            Spacer()
            Image(systemName: locked ? "lock.fill" : "wave.3.right").font(
              .system(size: 14, weight: .medium))
          }
          Spacer()
          HStack(alignment: .lastTextBaseline) {
            Text(kind.name)
              .font(
                kind == .premium
                  ? .system(size: 21, design: .serif)
                  : .system(size: kind == .physical ? 23 : 17, weight: .semibold))
            Spacer(minLength: 6)
            Text("•• " + digits).font(.system(size: 13, weight: .medium, design: .monospaced))
          }.lineLimit(1).minimumScaleFactor(0.78)
        }.foregroundStyle(ink).padding(kind == .premium ? 19 : 16)
      }
    }
  }

  private func mark(_ size: CGFloat, colors: [Color]) -> some View {
    LinearGradient(
      colors: colors, startPoint: .init(x: 0.15 + reflection, y: 0), endPoint: .bottomTrailing
    )
    .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
    .frame(width: size, height: size)
  }

  @ViewBuilder private var artwork: some View {
    switch kind {
    case .wallet:
      LinearGradient(
        colors: darkWallet
          ? [Color(white: 0.055), Color(white: 0.20), .black]
          : [Color(white: 0.96), Color(white: 0.81), Color(white: 0.96)],
        startPoint: .topLeading, endPoint: .bottomTrailing)
      Canvas { context, size in
        let center = CGPoint(x: size.width * 0.77, y: size.height * 0.52)
        let first = size.width * 0.145
        for i in 0..<29 {
          let radius = first + CGFloat(i) * 3.4
          let ring = CGRect(
            x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
          context.stroke(
            Path(ellipseIn: ring), with: .color(ink.opacity(i.isMultiple(of: 6) ? 0.28 : 0.10)),
            lineWidth: i.isMultiple(of: 6) ? 1 : 0.55)
        }
      }
    case .physical:
      LinearGradient(
        colors: [
          Color(red: 0.43, green: 0.015, blue: 0.08), Ink.red,
          Color(red: 0.99, green: 0.17, blue: 0.19),
        ], startPoint: .bottomLeading, endPoint: .topTrailing)
      Canvas { context, size in
        for (index, start) in [0.43, 0.65, 0.87].enumerated() {
          let top = size.width * start
          let bottom = top - size.height * 0.48
          let band = size.width * 0.22
          var fold = Path()
          fold.move(to: CGPoint(x: top, y: 0))
          fold.addLine(to: CGPoint(x: top + band, y: 0))
          fold.addLine(to: CGPoint(x: bottom + band, y: size.height))
          fold.addLine(to: CGPoint(x: bottom, y: size.height))
          fold.closeSubpath()
          context.fill(
            fold,
            with: .linearGradient(
              Gradient(colors: [.black.opacity(0.30), .white.opacity(index == 1 ? 0.18 : 0.08)]),
              startPoint: CGPoint(x: top, y: 0),
              endPoint: CGPoint(x: top + band * 0.80, y: band * 0.4)))
        }
      }
    case .premium:
      LinearGradient(
        colors: [
          Color(red: 0.70, green: 0.52, blue: 0.27), Color(red: 0.98, green: 0.90, blue: 0.71),
          gold, Color(red: 0.77, green: 0.59, blue: 0.34),
        ], startPoint: .topLeading, endPoint: .bottomTrailing)
      Canvas { context, size in
        for i in 0..<48 {
          var oval = context
          oval.translateBy(x: size.width * 0.5, y: size.height * 0.5)
          oval.rotate(by: .degrees(Double(i) * 3.75))
          let radius = size.height * 0.41
          oval.stroke(
            Path(
              ellipseIn: CGRect(
                x: -radius, y: -radius * 0.40, width: 2 * radius, height: radius * 0.80)),
            with: .color(ink.opacity(0.23)), lineWidth: 0.55)
        }
      }
      RoundedRectangle(cornerRadius: 13).strokeBorder(ink.opacity(0.35), lineWidth: 0.65).padding(5)
      RoundedRectangle(cornerRadius: 11).strokeBorder(.white.opacity(0.50), lineWidth: 0.65)
        .padding(8)
    }
  }
}
