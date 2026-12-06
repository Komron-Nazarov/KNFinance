import SwiftUI

struct CardFace: View {
  let kind: CardKind
  let digits: String
  let locked: Bool
  let reflection: CGFloat
  @Environment(\.colorScheme) private var scheme

  private var darkWallet: Bool { scheme == .dark }
  private var ink: Color {
    switch kind {
    case .wallet: darkWallet ? .white : Color(white: 0.13)
    case .physical: .white
    case .premium: Color(white: 0.12)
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
          mark(60, colors: [.black, .gray, .black])
            .position(x: 48, y: height * 0.50)
        }
        VStack {
          HStack {
            Text("KN FINANCE").font(
              kind == .premium ? .caption.bold() : .system(size: 10, weight: .bold)
            ).tracking(2)
            Spacer()
            Image(systemName: locked ? "lock.fill" : "wave.3.right").font(
              .system(size: 14, weight: .medium))
          }
          Spacer()
          HStack(alignment: .lastTextBaseline) {
            Text(kind.name)
              .font(
                kind == .premium
                  ? .subheadline.weight(.semibold)
                  : .system(size: 17, weight: .semibold))
            Spacer(minLength: 6)
            Text("•• " + digits).font(
              kind == .premium
                ? .footnote.monospacedDigit()
                : .system(size: 13, weight: .medium, design: .monospaced))
          }.lineLimit(1).minimumScaleFactor(0.78)
        }.foregroundStyle(ink).padding(kind == .premium ? 18 : 16)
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
          Color(red: 0.64, green: 0.015, blue: 0.12),
          Color(red: 0.30, green: 0.01, blue: 0.07),
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)
      EllipticalGradient(
        colors: [Color(red: 0.96, green: 0.055, blue: 0.19).opacity(0.92), .clear],
        center: UnitPoint(x: 0.72 + reflection * 0.10, y: 0.12),
        startRadiusFraction: 0, endRadiusFraction: 0.77)
    case .premium:
      LinearGradient(
        colors: [
          Color(red: 0.68, green: 0.47, blue: 0.19),
          Color(red: 1, green: 0.88, blue: 0.60),
          Color(red: 0.77, green: 0.55, blue: 0.26),
        ],
        startPoint: .topLeading, endPoint: .bottomTrailing)
    }
  }
}
