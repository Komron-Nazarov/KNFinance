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
          } else {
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
      GeometryReader { geometry in
        let diameter = min(geometry.size.width * 0.32, geometry.size.height * 0.62)
        let bronze = Color(red: 0.44, green: 0.26, blue: 0.12)
        let rose = Color(red: 0.80, green: 0.49, blue: 0.38)
        let champagne = Color(red: 1, green: 0.94, blue: 0.75)
        let foil = LinearGradient(
          colors: [bronze, rose, champagne, rose, bronze],
          startPoint: .init(x: -0.12 + reflection * 0.82, y: 0.82),
          endPoint: .init(x: 1.08 + reflection * 0.82, y: 0.20))
        ZStack {
          Circle()
            .fill(
              RadialGradient(
                colors: [champagne, .init(red: 0.88, green: 0.69, blue: 0.41), bronze],
                center: .init(x: 0.32 + reflection * 0.16, y: 0.20),
                startRadius: 0, endRadius: diameter * 0.88)
            )
            .overlay {
              Canvas { context, size in
                for index in 0..<22 {
                  let y = size.height * (0.24 + CGFloat(index) * 0.038)
                  var latitude = Path()
                  latitude.move(to: .init(x: 0, y: y))
                  latitude.addQuadCurve(
                    to: .init(x: size.width, y: y - size.height * 0.24),
                    control: .init(x: size.width * 0.60, y: y + size.height * 0.18))
                  context.stroke(latitude, with: .color(bronze.opacity(0.32)), lineWidth: 0.5)
                }
              }.clipShape(Circle())
            }
            .overlay(Circle().strokeBorder(foil, lineWidth: 1))
            .frame(width: diameter, height: diameter)
          // Only the near arc crosses the planet. Its far side disappears behind the disc.
          Canvas { context, size in
            let bounds = CGRect(origin: .zero, size: size)
            let disc = Path(
              ellipseIn: CGRect(
                x: bounds.midX - diameter / 2, y: bounds.midY - diameter / 2,
                width: diameter, height: diameter))
            func orbit(front: Bool) -> Path {
              var path = Path()
              path.addArc(
                center: .zero, radius: 1, startAngle: .degrees(front ? 0 : 180),
                endAngle: .degrees(front ? 180 : 360), clockwise: false)
              return path.applying(
                CGAffineTransform(translationX: bounds.midX, y: bounds.midY)
                  .rotated(by: -0.36).scaledBy(x: diameter * 0.89, y: diameter * 0.17))
            }
            var rear = context
            rear.clip(to: disc, style: .init(), options: .inverse)
            rear.stroke(orbit(front: false), with: .style(foil), lineWidth: 1)
            let near = orbit(front: true)
            context.stroke(near, with: .color(bronze.opacity(0.60)), lineWidth: 3)
            context.stroke(near, with: .style(foil), lineWidth: 1.8)
          }
        }
        .frame(width: diameter * 1.9, height: diameter * 1.14)
        .position(x: geometry.size.width * 0.68, y: geometry.size.height * 0.49)
        .accessibilityHidden(true)
      }
    }
  }
}
