//
//  CardFace.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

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
        if kind == .physical {
          physicalLayout
        } else {
          if kind == .wallet {
            mark(
              min(width * 0.23, height * 0.50),
              colors: darkWallet ? [.gray, .white, .gray] : [.black, .gray, .black]
            )
            .position(x: width * 0.77, y: height * 0.52)
          }
          VStack {
            HStack {
              Text("KN FINANCE").font(
                kind == .premium ? .caption.bold() : .system(size: 10, weight: .bold)
              ).tracking(2)
                .overlay(alignment: .bottomLeading) {
                  if kind == .premium {
                    Path { path in
                      path.move(to: .zero)
                      path.addLine(to: CGPoint(x: 62, y: 0.6))
                      path.addLine(to: CGPoint(x: 0, y: 1.2))
                      path.closeSubpath()
                    }
                    .fill(
                      LinearGradient(
                        colors: [
                          Color(red: 0.44, green: 0.28, blue: 0.15),
                          Color(red: 1, green: 0.94, blue: 0.78),
                          Color(red: 0.68, green: 0.47, blue: 0.24),
                        ],
                        startPoint: UnitPoint(x: reflection * 0.3, y: 0.5), endPoint: .trailing)
                    )
                    .frame(width: 62, height: 1.2).offset(y: 6)
                    .accessibilityHidden(true)
                  }
                }
              Spacer()
              Image(systemName: locked ? "lock.fill" : "wave.3.right").font(
                .system(size: 14, weight: .medium))
            }
            Spacer()
            HStack(alignment: .lastTextBaseline) {
              Text(kind == .premium ? "Premium Card" : kind.name)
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
  }

  private var physicalLayout: some View {
    VStack(alignment: .leading, spacing: 5) {
      HStack {
        mark(28, colors: [.white, Color(white: 0.8), .white])
        Text("KN FINANCE").font(.system(size: 11, weight: .bold)).tracking(1.8)
        Spacer()
        Text(kind.name).font(.caption.weight(.medium))
      }
      Spacer(minLength: 2)
      HStack(spacing: 8) {
        Canvas { context, size in
          context.scaleBy(x: size.width / 36, y: size.height / 27)
          let chip = CGRect(x: 0, y: 0, width: 36, height: 27)
          context.fill(
            Path(roundedRect: chip, cornerRadius: 5),
            with: .linearGradient(
              Gradient(colors: [.init(white: 0.72), .white, .init(white: 0.55)]),
              startPoint: .zero, endPoint: CGPoint(x: 36, y: 27)))
          let etch = GraphicsContext.Shading.color(.black.opacity(0.45))
          context.stroke(
            Path(roundedRect: CGRect(x: 11, y: 7, width: 14, height: 13), cornerRadius: 3),
            with: etch, lineWidth: 0.8)
          var contacts = Path()
          for y in [8, 19] {
            contacts.move(to: CGPoint(x: 0, y: y))
            contacts.addLine(to: CGPoint(x: 12, y: y))
            contacts.move(to: CGPoint(x: 24, y: y))
            contacts.addLine(to: CGPoint(x: 36, y: y))
          }
          contacts.move(to: CGPoint(x: 18, y: 0))
          contacts.addLine(to: CGPoint(x: 18, y: 7))
          contacts.move(to: CGPoint(x: 18, y: 20))
          contacts.addLine(to: CGPoint(x: 18, y: 27))
          context.stroke(contacts, with: etch, lineWidth: 0.8)
        }.frame(width: 36, height: 27)
        Image(systemName: locked ? "lock.fill" : "wave.3.right").font(.subheadline)
      }
      Text("••••  ••••  ••••  " + digits)
        .font(.system(size: 17, weight: .medium, design: .monospaced))
        .tracking(1).lineLimit(1).minimumScaleFactor(0.65)
        .padding(.top, 3)
    }.padding(18).foregroundStyle(.white)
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
      Canvas { context, size in
        // The facets meet at one off-centre vertex, like the cut of a ruby.
        let vertex = CGPoint(x: size.width * 0.77, y: size.height * 0.48)
        let outline: [CGPoint] = [
          .init(x: 0.49, y: 0), .init(x: 0.78, y: 0), .init(x: 1, y: 0.13),
          .init(x: 1, y: 0.65), .init(x: 0.89, y: 1), .init(x: 0.52, y: 1),
        ]
        let tones: [Color] = [
          .white.opacity(0.10), .black.opacity(0.10), .white.opacity(0.17),
          .black.opacity(0.19), .white.opacity(0.07),
        ]
        for (index, tone) in tones.enumerated() {
          let first = outline[index]
          let next = outline[index + 1]
          var facet = Path()
          facet.move(to: vertex)
          facet.addLine(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
          facet.addLine(to: CGPoint(x: next.x * size.width, y: next.y * size.height))
          facet.closeSubpath()
          context.fill(
            facet,
            with: .linearGradient(
              Gradient(colors: [tone, tone.opacity(0.2)]), startPoint: vertex,
              endPoint: CGPoint(x: first.x * size.width, y: first.y * size.height)))
        }
        var sheen = Path()
        let shift = size.height * reflection * 0.08
        sheen.move(to: CGPoint(x: -10, y: size.height * 0.24 + shift))
        sheen.addQuadCurve(
          to: CGPoint(x: size.width + 10, y: size.height * 0.14 + shift),
          control: CGPoint(x: size.width * 0.36, y: size.height * 0.79 + shift))
        var softLight = context
        softLight.addFilter(.blur(radius: 6))
        softLight.stroke(sheen, with: .color(.white.opacity(0.16)), lineWidth: 7)
      }
    case .premium:
      LinearGradient(
        colors: [
          Color(red: 0.74, green: 0.56, blue: 0.31),
          Color(red: 0.97, green: 0.86, blue: 0.66),
          Color(red: 0.88, green: 0.72, blue: 0.47),
          Color(red: 0.76, green: 0.58, blue: 0.34),
        ], startPoint: UnitPoint(x: 0.08 + reflection * 0.16, y: 0), endPoint: .bottomTrailing)
      Canvas { context, size in
        // Both engraved fans originate above the product name and taper at the card edge.
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
          CGPoint(x: x * size.width, y: y * size.height)
        }
        let shift = reflection * 0.20
        let foil = GraphicsContext.Shading.linearGradient(
          Gradient(colors: [
            Color(red: 0.43, green: 0.25, blue: 0.10).opacity(0.66),
            Color(red: 1, green: 0.95, blue: 0.79),
            Color(red: 0.57, green: 0.36, blue: 0.17).opacity(0.63),
            Color(red: 1, green: 0.90, blue: 0.67),
          ]), startPoint: point(0.08 + shift, 0.6), endPoint: point(0.90 + shift, 0.28))
        for thread in 0...7 {
          let t = CGFloat(thread) / 7
          var lines = Path()
          let junction = point(0.103, 0.715)
          lines.move(to: junction)
          lines.addCurve(
            to: point(0.505 + 0.028 * t, -0.02),
            control1: point(0.29 + 0.04 * t, 0.54 + 0.065 * t),
            control2: point(0.27 + 0.10 * t, 0.29 - 0.06 * t))
          lines.move(to: junction)
          lines.addCurve(
            to: point(0.40, 0.67 + 0.038 * t),
            control1: point(0.24, 0.56 - 0.05 * t),
            control2: point(0.31 + 0.04 * t, 0.46 + 0.09 * t))
          lines.addCurve(
            to: point(1.01, 0.965 + 0.012 * t),
            control1: point(0.59, 1.06 - 0.10 * t),
            control2: point(0.72, 0.88 + 0.08 * t))
          context.stroke(lines, with: foil, lineWidth: thread == 0 ? 0.75 : 0.42)
        }
      }.accessibilityHidden(true)
      GeometryReader { geometry in
        let size = geometry.size
        let diameter = min(size.width * 0.47, size.height * 0.82)
        let bronze = Color(red: 0.42, green: 0.27, blue: 0.14)
        let rose = Color(red: 0.79, green: 0.55, blue: 0.39)
        let ivory = Color(red: 1, green: 0.94, blue: 0.76)
        let shift = reflection * 0.68
        ZStack {
          // Opposing light and shadow edges make the actual KN mark read as stamped metal.
          Image("Monogram").resizable().scaledToFit().luminanceToAlpha()
            .colorMultiply(bronze).offset(x: 0.8, y: 1.4)
          ZStack {
            LinearGradient(
              colors: [bronze, rose, ivory, rose, bronze],
              startPoint: .init(x: 0.04 + shift, y: 0.85),
              endPoint: .init(x: 0.96 + shift, y: 0.18))
            Canvas { context, bounds in
              var cuts = Path()
              for x in stride(from: -bounds.height, through: bounds.width, by: 2.6) {
                cuts.move(to: .init(x: x, y: bounds.height))
                cuts.addLine(to: .init(x: x + bounds.height, y: 0))
              }
              context.stroke(cuts, with: .color(bronze.opacity(0.38)), lineWidth: 0.45)
            }
          }.mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
        }
        .frame(width: diameter, height: diameter)
        .position(x: size.width * 0.68, y: size.height * 0.49)
        .accessibilityHidden(true)
      }
    }
  }
}
