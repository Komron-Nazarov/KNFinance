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
      Canvas { context, size in
        // Stagger the KN seal and let the embossing disappear toward the lettering.
        guard let seal = context.resolveSymbol(id: "KN") else { return }
        let step = size.height * 0.23
        for row in -1...5 {
          for column in 0...5 {
            let x = size.width * 0.44 + step * (CGFloat(column) + (row.isMultiple(of: 2) ? 0 : 0.5))
            let y = CGFloat(row) * step + step * 0.42
            let depth = min(1, max(0, (x / size.width - 0.42) * 2.1))
            var stamp = context
            stamp.opacity = depth * 0.32
            stamp.draw(seal, in: CGRect(x: x, y: y, width: step * 0.61, height: step * 0.61))
          }
        }
      } symbols: {
        mark(32, colors: [.black, .white.opacity(0.7), .black]).tag("KN")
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
        // Original mountain engraving, with a fine lit edge on each ridge.
        let peaks: [CGPoint] = [
          .init(x: 0.38, y: 0.81), .init(x: 0.50, y: 0.67), .init(x: 0.55, y: 0.69),
          .init(x: 0.69, y: 0.43), .init(x: 0.73, y: 0.49), .init(x: 0.83, y: 0.29),
          .init(x: 0.89, y: 0.42), .init(x: 0.94, y: 0.39), .init(x: 1.04, y: 0.58),
        ]
        let engraving = GraphicsContext.Shading.linearGradient(
          Gradient(colors: [.clear, .black.opacity(0.28), .black.opacity(0.16)]),
          startPoint: .init(x: size.width * 0.38, y: 0),
          endPoint: .init(x: size.width, y: 0))
        for level in 0..<17 {
          var ridge = Path()
          for (i, peak) in peaks.enumerated() {
            let depth = CGFloat(level) / 16
            let y = peak.y + depth * (0.29 + 0.08 * cos(CGFloat(i)))
            let point = CGPoint(x: peak.x * size.width, y: y * size.height)
            if i == 0 { ridge.move(to: point) } else { ridge.addLine(to: point) }
          }
          context.stroke(ridge, with: engraving, lineWidth: 0.55)
          if level == 0 {
            context.stroke(
              ridge.offsetBy(dx: 0, dy: -0.8), with: .color(.white.opacity(0.42)), lineWidth: 0.65)
          }
        }
      }
    }
  }
}
