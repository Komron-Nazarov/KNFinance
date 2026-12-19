////
////  CardFace.swift
////  KNFinance
////
////  Created by Komron Nazarov on 05/12/26.
////
//
//import SwiftUI
//
//private enum PremiumMetal {
//  static let graphite = Color(red: 0.075, green: 0.066, blue: 0.058)
//  static let umber = Color(red: 0.23, green: 0.16, blue: 0.10)
//  static let bronze = Color(red: 0.60, green: 0.36, blue: 0.17)
//  static let gold = Color(red: 0.83, green: 0.60, blue: 0.30)
//  static let champagne = Color(red: 1, green: 0.90, blue: 0.70)
//}
//
//struct CardFace: View {
//  let kind: CardKind
//  let digits: String
//  let owner: String
//  let number: String?
//  let locked: Bool
//  var animateSurface = false
//  @Environment(\.scenePhase) private var scene
//  let reflection: CGFloat
//  @Environment(\.colorScheme) private var scheme
//
//  private var darkWallet: Bool { scheme == .dark }
//  private var ink: Color {
//    switch kind {
//    case .wallet: darkWallet ? .white : Color(white: 0.13)
//    case .physical: .white
//    case .premium: PremiumMetal.champagne
//    }
//  }
//
//  var body: some View {
//    GeometryReader { geometry in
//      let width = geometry.size.width
//      let height = geometry.size.height
//      ZStack {
//        artwork
//        Group {
//          if kind == .wallet {
//            mark(
//              min(width * 0.23, height * 0.50),
//              colors: darkWallet ? [.gray, .white, .gray] : [.black, .gray, .black]
//            )
//            .position(x: width * 0.77, y: height * 0.52)
//          }
//          if kind != .wallet {
//            chip.position(x: 34, y: height * 0.52)
//          }
//          if kind == .physical {
//            mark(min(width * 0.22, height * 0.45), colors: [.white, Color(white: 0.78), .white])
//              .position(x: width * 0.77, y: height * 0.50)
//          }
//          VStack {
//            HStack {
//              Text("KN FINANCE").font(
//                kind == .premium ? .caption.bold() : .system(size: 10, weight: .bold)
//              ).tracking(2)
//              Spacer()
//              Image(systemName: locked ? "lock.fill" : "wave.3.right").font(
//                .system(size: 14, weight: .medium))
//                .foregroundStyle(kind == .premium ? PremiumMetal.graphite : ink)
//            }
//            Spacer()
//            if let number {
//              VStack(alignment: .leading, spacing: height * 0.026) {
//                Text(number)
//                  .font(.system(size: width * 0.051, weight: .medium, design: .monospaced))
//                HStack(alignment: .lastTextBaseline) {
//                  Text(owner).font(.system(size: width * 0.033, weight: .semibold)).tracking(1)
//                  Spacer(minLength: 8)
//                  Text(kind.name).font(.system(size: width * 0.032, weight: .medium))
//                }
//              }.lineLimit(1).minimumScaleFactor(0.78)
//            } else {
//            HStack(alignment: .lastTextBaseline) {
//              Text(kind.name)
//                .font(
//                  kind == .premium
//                    ? .subheadline.weight(.semibold)
//                    : .system(size: 17, weight: .semibold))
//              Spacer(minLength: 6)
//              Text("•• " + digits).font(
//                kind == .premium
//                  ? .footnote.monospacedDigit()
//                  : .system(size: 13, weight: .medium, design: .monospaced))
//            }.lineLimit(1).minimumScaleFactor(0.78)
//            }
//          }.foregroundStyle(ink).padding(kind == .premium ? 18 : 16)
//        }
//      }
//    }
//  }
//
//  private var chip: some View {
//    Canvas { context, size in
//      context.scaleBy(x: size.width / 36, y: size.height / 27)
//      let chip = CGRect(x: 0, y: 0, width: 36, height: 27)
//      context.fill(
//        Path(roundedRect: chip, cornerRadius: 5),
//        with: .linearGradient(
//          Gradient(colors: kind == .premium ? [Color(red: 0.78, green: 0.60, blue: 0.32), Color(red: 1, green: 0.94, blue: 0.77), Color(red: 0.70, green: 0.49, blue: 0.24)] : [.init(white: 0.72), .white, .init(white: 0.55)]),
//          startPoint: .zero, endPoint: CGPoint(x: 36, y: 27)))
//      let etch = GraphicsContext.Shading.color(.black.opacity(0.45))
//      context.stroke(
//        Path(roundedRect: CGRect(x: 11, y: 7, width: 14, height: 13), cornerRadius: 3),
//        with: etch, lineWidth: 0.8)
//      var contacts = Path()
//      for y in [8, 19] {
//        contacts.move(to: CGPoint(x: 0, y: y))
//        contacts.addLine(to: CGPoint(x: 12, y: y))
//        contacts.move(to: CGPoint(x: 24, y: y))
//        contacts.addLine(to: CGPoint(x: 36, y: y))
//      }
//      contacts.move(to: CGPoint(x: 18, y: 0))
//      contacts.addLine(to: CGPoint(x: 18, y: 7))
//      contacts.move(to: CGPoint(x: 18, y: 20))
//      contacts.addLine(to: CGPoint(x: 18, y: 27))
//      context.stroke(contacts, with: etch, lineWidth: 0.8)
//    }.frame(width: 36, height: 27)
//  }
//
//  private func mark(_ size: CGFloat, colors: [Color]) -> some View {
//    LinearGradient(
//      colors: colors, startPoint: .init(x: 0.15 + reflection, y: 0), endPoint: .bottomTrailing
//    )
//    .mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
//    .frame(width: size, height: size)
//  }
//
//  @ViewBuilder private var artwork: some View {
//    switch kind {
//    case .wallet:
//      LinearGradient(
//        colors: darkWallet
//          ? [Color(white: 0.055), Color(white: 0.20), .black]
//          : [Color(white: 0.96), Color(white: 0.81), Color(white: 0.96)],
//        startPoint: .topLeading, endPoint: .bottomTrailing)
//      let moving = animateSurface && scene == .active
//      TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !moving)) { tick in
//        let phase = moving ? tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) / 5 : 0
//        Canvas { context, size in
//        let center = CGPoint(x: size.width * 0.77, y: size.height * 0.52)
//        let first = size.width * 0.145
//        for i in 0..<29 {
//          let wave = sin(2 * .pi * phase - Double(i) * 0.40)
//          let radius = first + CGFloat(i) * 3.4 + (moving ? wave * 1.8 : 0)
//          let ring = CGRect(
//            x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
//          context.stroke(
//            Path(ellipseIn: ring), with: .color(ink.opacity(i.isMultiple(of: 6) ? 0.28 : 0.12 + (moving ? 0.07 * wave : 0))),
//            lineWidth: i.isMultiple(of: 6) ? 1 : 0.55)
//        }
//      }
//      }
//      if animateSurface && scene == .active {
//        TimelineView(.animation(minimumInterval: 1.0 / 24)) { tick in
//          let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9) / 9
//          let x = 0.60 + 0.46 * sin(phase * 2 * .pi)
//          LinearGradient(colors: [.clear, .white.opacity(darkWallet ? 0.16 : 0.22), .clear],
//                         startPoint: .init(x: x - 0.22, y: 0.25),
//                         endPoint: .init(x: x + 0.20, y: 0.68))
//        }
//      }
//    case .physical:
//      LinearGradient(
//        colors: [
//          Color(red: 0.64, green: 0.015, blue: 0.12),
//          Color(red: 0.30, green: 0.01, blue: 0.07),
//        ],
//        startPoint: .topLeading, endPoint: .bottomTrailing)
//      EllipticalGradient(
//        colors: [Color(red: 0.96, green: 0.055, blue: 0.19).opacity(0.92), .clear],
//        center: UnitPoint(x: 0.72 + reflection * 0.10, y: 0.12),
//        startRadiusFraction: 0, endRadiusFraction: 0.77)
//      Canvas { context, size in
//        // The facets meet at one off-centre vertex, like the cut of a ruby.
//        let vertex = CGPoint(x: size.width * 0.77, y: size.height * 0.48)
//        let outline: [CGPoint] = [
//          .init(x: 0.49, y: 0), .init(x: 0.78, y: 0), .init(x: 1, y: 0.13),
//          .init(x: 1, y: 0.65), .init(x: 0.89, y: 1), .init(x: 0.52, y: 1),
//        ]
//        let tones: [Color] = [
//          .white.opacity(0.10), .black.opacity(0.10), .white.opacity(0.17),
//          .black.opacity(0.19), .white.opacity(0.07),
//        ]
//        for (index, tone) in tones.enumerated() {
//          let first = outline[index]
//          let next = outline[index + 1]
//          var facet = Path()
//          facet.move(to: vertex)
//          facet.addLine(to: CGPoint(x: first.x * size.width, y: first.y * size.height))
//          facet.addLine(to: CGPoint(x: next.x * size.width, y: next.y * size.height))
//          facet.closeSubpath()
//          context.fill(
//            facet,
//            with: .linearGradient(
//              Gradient(colors: [tone, tone.opacity(0.2)]), startPoint: vertex,
//              endPoint: CGPoint(x: first.x * size.width, y: first.y * size.height)))
//        }
//        var sheen = Path()
//        let shift = size.height * reflection * 0.08
//        sheen.move(to: CGPoint(x: -10, y: size.height * 0.24 + shift))
//        sheen.addQuadCurve(
//          to: CGPoint(x: size.width + 10, y: size.height * 0.14 + shift),
//          control: CGPoint(x: size.width * 0.36, y: size.height * 0.79 + shift))
//        var softLight = context
//        softLight.addFilter(.blur(radius: 6))
//        softLight.stroke(sheen, with: .color(.white.opacity(0.16)), lineWidth: 7)
//      }
//    case .premium:
//      LinearGradient(colors: [PremiumMetal.umber, PremiumMetal.graphite, .black],
//                     startPoint: .topLeading, endPoint: .bottomTrailing)
//      PremiumBevel(reflection: reflection)
//      LinearGradient(stops: [
//        .init(color: .clear, location: 0.65),
//        .init(color: PremiumMetal.graphite.opacity(0.93), location: 1),
//      ], startPoint: .top, endPoint: .bottom)
//      GeometryReader { geometry in
//        let size = geometry.size
//        let diameter = min(size.width * 0.35, size.height * 0.62)
//        mark(diameter, colors: [PremiumMetal.graphite, PremiumMetal.umber, PremiumMetal.graphite])
//          .shadow(color: PremiumMetal.champagne.opacity(0.75), radius: 0.4, x: 0, y: 1)
//          .position(x: size.width * 0.77, y: size.height * 0.44)
//          .accessibilityHidden(true)
//      }
//    }
//  }
//}
//
//private struct PremiumBevel: View {
//  let reflection: CGFloat
//  var reverse = false
//
//  var body: some View {
//    Canvas { context, size in
//      let width = size.width
//      let height = size.height
//
//      // The bevel follows the diagonal cut of the KN monogram.
//      let upper = CGPoint(x: width * (reverse ? 0.89 : 0.72), y: -1)
//      let elbow = CGPoint(x: width * (reverse ? 0.74 : 0.47), y: height * 0.42)
//      let lower = CGPoint(x: width * (reverse ? 1.04 : 0.86), y: height + 1)
//      var goldPlate = Path()
//      goldPlate.move(to: upper)
//      goldPlate.addLine(to: elbow)
//      goldPlate.addLine(to: lower)
//      goldPlate.addLine(to: CGPoint(x: width + 1, y: height + 1))
//      goldPlate.addLine(to: CGPoint(x: width + 1, y: -1))
//      goldPlate.closeSubpath()
//      let flash = 0.50 + reflection * 0.22
//      let finish = Gradient(stops: [
//        .init(color: PremiumMetal.bronze, location: 0),
//        .init(color: PremiumMetal.gold, location: 0.23),
//        .init(color: PremiumMetal.champagne, location: flash),
//        .init(color: PremiumMetal.gold, location: 0.75),
//        .init(color: PremiumMetal.bronze, location: 1),
//      ])
//      context.fill(goldPlate, with: .linearGradient(
//        finish, startPoint: CGPoint(x: width * 0.53, y: height * 0.88),
//        endPoint: CGPoint(x: width, y: height * 0.06)))
//
//      var brushing = context
//      brushing.clip(to: goldPlate)
//      var grain = Path()
//      for y in stride(from: 0.0, to: height, by: 2.6) {
//        grain.move(to: CGPoint(x: width * 0.46, y: y))
//        grain.addLine(to: CGPoint(x: width, y: y - height * 0.14))
//      }
//      brushing.stroke(grain, with: .color(PremiumMetal.graphite.opacity(0.14)), lineWidth: 0.45)
//
//      for index in 0..<7 {
//        let offset = width * 0.009 * CGFloat(index)
//        var engraving = Path()
//        engraving.move(to: CGPoint(x: upper.x - offset, y: upper.y))
//        engraving.addLine(to: CGPoint(x: elbow.x - offset, y: elbow.y))
//        engraving.addLine(to: CGPoint(x: lower.x - offset, y: lower.y))
//        let accent = index.isMultiple(of: 3)
//        context.stroke(engraving, with: .linearGradient(
//          Gradient(colors: [PremiumMetal.bronze.opacity(0.36),
//                            PremiumMetal.champagne.opacity(accent ? 0.86 : 0.35),
//                            PremiumMetal.bronze.opacity(0.15)]),
//          startPoint: .zero, endPoint: CGPoint(x: width * 0.73, y: height)),
//          style: StrokeStyle(lineWidth: accent ? 0.95 : 0.55, lineJoin: .round))
//      }
//    }.accessibilityHidden(true)
//  }
//}
//
//struct CardReverse: View {
//  let kind: CardKind
//  let owner, digits: String
//  let number: String?
//  let reflection: CGFloat
//  @Environment(\.colorScheme) private var scheme
//
//  private var stock: [Color] {
//    switch kind {
//    case .premium: [PremiumMetal.umber, PremiumMetal.graphite, .black]
//    case .physical: [Ink.red, Color(red: 0.55, green: 0.01, blue: 0.11), Color(red: 0.31, green: 0.01, blue: 0.06)]
//    case .wallet: scheme == .dark ? [.black, Color(white: 0.19), .black] : [Color(white: 0.97), Color(white: 0.82), .white]
//    }
//  }
//
//  var body: some View {
//    GeometryReader { geo in
//      let w = geo.size.width, h = geo.size.height
//      let ink: Color = switch kind {
//      case .premium: PremiumMetal.champagne
//      case .wallet: scheme == .light ? .black : .white
//      case .physical: .white
//      }
//      ZStack {
//        LinearGradient(colors: stock, startPoint: .topLeading, endPoint: .bottomTrailing)
//        Canvas { ctx, size in
//          let focus = CGPoint(x: w * 0.86, y: h * 0.72)
//          switch kind {
//          case .wallet:
//            for i in 0..<25 {
//              let r = h * (0.12 + CGFloat(i) * 0.035)
//              let bounds = CGRect(x: focus.x-r, y: focus.y-r, width: 2*r, height: 2*r)
//              var arc = Path()
//              arc.addArc(center: focus, radius: r, startAngle: .degrees(-154 + Double(i)),
//                         endAngle: .degrees(153), clockwise: false)
//              ctx.stroke(arc, with: .linearGradient(Gradient(colors: [.clear, ink.opacity(0.36), ink.opacity(0.06)]),
//                                                    startPoint: bounds.origin, endPoint: focus), lineWidth: 0.8)
//            }
//          case .physical:
//            let corners = [CGPoint(x: w*0.40,y: 0), CGPoint(x: w*0.76,y: 0), CGPoint(x: w,y: h*0.25),
//                           CGPoint(x: w,y: h), CGPoint(x: w*0.65,y: h)]
//            for i in 1..<corners.count {
//              var facet = Path()
//              facet.move(to: focus)
//              facet.addLine(to: corners[i-1])
//              facet.addLine(to: corners[i])
//              facet.closeSubpath()
//              ctx.fill(facet, with: .linearGradient(Gradient(colors: [i.isMultiple(of: 2) ? .white.opacity(0.17) : .black.opacity(0.20), .clear]), startPoint: focus, endPoint: corners[i]))
//            }
//          case .premium:
//            break
//          }
//        }
//        if kind == .premium {
//          PremiumBevel(reflection: reflection, reverse: true)
//        }
//        if kind != .wallet {
//          Rectangle().fill(LinearGradient(colors: [Color(white: 0.10), Color(white: 0.22), Color(white: 0.08)], startPoint: .leading, endPoint: .trailing))
//            .frame(height: h * 0.16).position(x: w / 2, y: h * 0.23)
//        }
//        VStack(alignment: .leading, spacing: 5) {
//          Spacer()
//          HStack(alignment: .bottom) {
//            VStack(alignment: .leading, spacing: h * 0.068) {
//              VStack(alignment: .leading, spacing: 4) {
//                Text("НОМЕР КАРТЫ").font(.system(size: 8, weight: .medium)).tracking(1.5).opacity(0.74)
//                Text(number ?? "••••  ••••  ••••  " + digits)
//                  .font(.system(size: w * 0.054, weight: .medium, design: .monospaced))
//                  .lineLimit(1).minimumScaleFactor(0.72)
//              }
//              VStack(alignment: .leading, spacing: 3) {
//                Text("ВЛАДЕЛЕЦ").font(.system(size: 8, weight: .medium)).tracking(1.5).opacity(0.74)
//                Text(number == nil ? "••••  •••••••" : owner)
//                  .font(.system(size: w * 0.036, weight: .semibold)).tracking(1.1)
//              }
//            }
//            Spacer(minLength: 4)
//            ink.mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
//              .frame(width: h * 0.18, height: h * 0.18)
//          }
//        }.padding(w * 0.06).foregroundStyle(ink)
//      }
//    }
//  }
//}
//
//  CardFace.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

import SwiftUI

private enum PremiumMetal {
  static let graphite = Color(red: 0.075, green: 0.066, blue: 0.058)
  static let umber = Color(red: 0.23, green: 0.16, blue: 0.10)
  static let bronze = Color(red: 0.60, green: 0.36, blue: 0.17)
  static let gold = Color(red: 0.83, green: 0.60, blue: 0.30)
  static let champagne = Color(red: 1, green: 0.90, blue: 0.70)
}

struct CardFace: View {
  let kind: CardKind
  let digits: String
  let owner: String
  let number: String?
  let locked: Bool
  var animateSurface = false
  @Environment(\.scenePhase) private var scene
  let reflection: CGFloat
  @Environment(\.colorScheme) private var scheme

  private var darkWallet: Bool { scheme == .dark }
  private var ink: Color {
    switch kind {
    case .wallet: darkWallet ? .white : Color(white: 0.13)
    case .physical: .white
    case .premium: PremiumMetal.champagne
    }
  }

  var body: some View {
    GeometryReader { geometry in
      let width = geometry.size.width
      let height = geometry.size.height
      ZStack {
        artwork
        Group {
          if kind == .wallet {
            mark(
              min(width * 0.23, height * 0.50),
              colors: darkWallet ? [.gray, .white, .gray] : [.black, .gray, .black]
            )
            .position(x: width * 0.77, y: height * 0.52)
          }
          if kind != .wallet {
            chip.position(x: 34, y: height * 0.52)
          }
          if kind == .physical {
            mark(min(width * 0.22, height * 0.45), colors: [.white, Color(white: 0.78), .white])
              .position(x: width * 0.77, y: height * 0.50)
          }
          VStack {
            HStack {
              Text("KN FINANCE").font(
                kind == .premium ? .caption.bold() : .system(size: 10, weight: .bold)
              ).tracking(2)
              Spacer()
              Image(systemName: locked ? "lock.fill" : "wave.3.right").font(
                .system(size: 14, weight: .medium))
                .foregroundStyle(kind == .premium ? PremiumMetal.graphite : ink)
            }
            Spacer()
            if let number {
              VStack(alignment: .leading, spacing: height * 0.026) {
                Text(number)
                  .font(.system(size: width * 0.051, weight: .medium, design: .monospaced))
                HStack(alignment: .lastTextBaseline) {
                  Text(owner).font(.system(size: width * 0.033, weight: .semibold)).tracking(1)
                  Spacer(minLength: 8)
                  Text(kind.name).font(.system(size: width * 0.032, weight: .medium))
                }
              }.lineLimit(1).minimumScaleFactor(0.78)
            } else {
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
            }
          }.foregroundStyle(ink).padding(kind == .premium ? 18 : 16)
        }
      }
    }
  }

  private var chip: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 36, y: size.height / 27)
      let chip = CGRect(x: 0, y: 0, width: 36, height: 27)
      context.fill(
        Path(roundedRect: chip, cornerRadius: 5),
        with: .linearGradient(
          Gradient(colors: kind == .premium ? [Color(red: 0.78, green: 0.60, blue: 0.32), Color(red: 1, green: 0.94, blue: 0.77), Color(red: 0.70, green: 0.49, blue: 0.24)] : [.init(white: 0.72), .white, .init(white: 0.55)]),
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
      let moving = animateSurface && scene == .active
      TimelineView(.animation(minimumInterval: 1.0 / 24, paused: !moving)) { tick in
        let phase = moving ? tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) / 5 : 0
        Canvas { context, size in
        let center = CGPoint(x: size.width * 0.77, y: size.height * 0.52)
        let first = size.width * 0.145
        for i in 0..<29 {
          let wave = sin(2 * .pi * phase - Double(i) * 0.40)
          let radius = first + CGFloat(i) * 3.4 + (moving ? wave * 1.8 : 0)
          let ring = CGRect(
            x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius)
          context.stroke(
            Path(ellipseIn: ring), with: .color(ink.opacity(i.isMultiple(of: 6) ? 0.28 : 0.12 + (moving ? 0.07 * wave : 0))),
            lineWidth: i.isMultiple(of: 6) ? 1 : 0.55)
        }
      }
      }
      if animateSurface && scene == .active {
        TimelineView(.animation(minimumInterval: 1.0 / 24)) { tick in
          let phase = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 9) / 9
          let x = 0.60 + 0.46 * sin(phase * 2 * .pi)
          LinearGradient(colors: [.clear, .white.opacity(darkWallet ? 0.16 : 0.22), .clear],
                         startPoint: .init(x: x - 0.22, y: 0.25),
                         endPoint: .init(x: x + 0.20, y: 0.68))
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
      LinearGradient(colors: [PremiumMetal.umber, PremiumMetal.graphite, .black],
                     startPoint: .topLeading, endPoint: .bottomTrailing)
      PremiumBevel(reflection: reflection)
      LinearGradient(stops: [
        .init(color: .clear, location: 0.65),
        .init(color: PremiumMetal.graphite.opacity(0.93), location: 1),
      ], startPoint: .top, endPoint: .bottom)
      GeometryReader { geometry in
        let size = geometry.size
        let diameter = min(size.width * 0.35, size.height * 0.62)
        mark(diameter, colors: [PremiumMetal.graphite, PremiumMetal.umber, PremiumMetal.graphite])
          .shadow(color: PremiumMetal.champagne.opacity(0.75), radius: 0.4, x: 0, y: 1)
          .position(x: size.width * 0.77, y: size.height * 0.44)
          .accessibilityHidden(true)
      }
    }
  }
}

private struct PremiumBevel: View {
  let reflection: CGFloat
  var reverse = false

  var body: some View {
    Canvas { context, size in
      let width = size.width
      let height = size.height

      // The bevel follows the diagonal cut of the KN monogram.
      let upper = CGPoint(x: width * (reverse ? 0.89 : 0.72), y: -1)
      let elbow = CGPoint(x: width * (reverse ? 0.74 : 0.47), y: height * 0.42)
      let lower = CGPoint(x: width * (reverse ? 1.04 : 0.86), y: height + 1)
      var goldPlate = Path()
      goldPlate.move(to: upper)
      goldPlate.addLine(to: elbow)
      goldPlate.addLine(to: lower)
      goldPlate.addLine(to: CGPoint(x: width + 1, y: height + 1))
      goldPlate.addLine(to: CGPoint(x: width + 1, y: -1))
      goldPlate.closeSubpath()
      let flash = 0.50 + reflection * 0.22
      let finish = Gradient(stops: [
        .init(color: PremiumMetal.bronze, location: 0),
        .init(color: PremiumMetal.gold, location: 0.23),
        .init(color: PremiumMetal.champagne, location: flash),
        .init(color: PremiumMetal.gold, location: 0.75),
        .init(color: PremiumMetal.bronze, location: 1),
      ])
      context.fill(goldPlate, with: .linearGradient(
        finish, startPoint: CGPoint(x: width * 0.53, y: height * 0.88),
        endPoint: CGPoint(x: width, y: height * 0.06)))

      var brushing = context
      brushing.clip(to: goldPlate)
      var grain = Path()
      for y in stride(from: 0.0, to: height, by: 2.6) {
        grain.move(to: CGPoint(x: width * 0.46, y: y))
        grain.addLine(to: CGPoint(x: width, y: y - height * 0.14))
      }
      brushing.stroke(grain, with: .color(PremiumMetal.graphite.opacity(0.14)), lineWidth: 0.45)

      for index in 0..<7 {
        let offset = width * 0.009 * CGFloat(index)
        var engraving = Path()
        engraving.move(to: CGPoint(x: upper.x - offset, y: upper.y))
        engraving.addLine(to: CGPoint(x: elbow.x - offset, y: elbow.y))
        engraving.addLine(to: CGPoint(x: lower.x - offset, y: lower.y))
        let accent = index.isMultiple(of: 3)
        context.stroke(engraving, with: .linearGradient(
          Gradient(colors: [PremiumMetal.bronze.opacity(0.36),
                            PremiumMetal.champagne.opacity(accent ? 0.86 : 0.35),
                            PremiumMetal.bronze.opacity(0.15)]),
          startPoint: .zero, endPoint: CGPoint(x: width * 0.73, y: height)),
          style: StrokeStyle(lineWidth: accent ? 0.95 : 0.55, lineJoin: .round))
      }
    }.accessibilityHidden(true)
  }
}

struct CardReverse: View {
  let kind: CardKind
  let owner, digits: String
  let number: String?
  let reflection: CGFloat
  @Environment(\.colorScheme) private var scheme

  private var stock: [Color] {
    switch kind {
    case .premium: [PremiumMetal.umber, PremiumMetal.graphite, .black]
    case .physical: [Ink.red, Color(red: 0.55, green: 0.01, blue: 0.11), Color(red: 0.31, green: 0.01, blue: 0.06)]
    case .wallet: scheme == .dark ? [.black, Color(white: 0.19), .black] : [Color(white: 0.97), Color(white: 0.82), .white]
    }
  }

  var body: some View {
    GeometryReader { geo in
      let w = geo.size.width, h = geo.size.height
      let ink: Color = switch kind {
      case .premium: PremiumMetal.champagne
      case .wallet: scheme == .light ? .black : .white
      case .physical: .white
      }
      ZStack {
        LinearGradient(colors: stock, startPoint: .topLeading, endPoint: .bottomTrailing)
        Canvas { ctx, size in
          let focus = CGPoint(x: w * 0.86, y: h * 0.72)
          switch kind {
          case .wallet:
            for i in 0..<25 {
              let r = h * (0.12 + CGFloat(i) * 0.035)
              let bounds = CGRect(x: focus.x-r, y: focus.y-r, width: 2*r, height: 2*r)
              var arc = Path()
              arc.addArc(center: focus, radius: r, startAngle: .degrees(-154 + Double(i)),
                         endAngle: .degrees(153), clockwise: false)
              ctx.stroke(arc, with: .linearGradient(Gradient(colors: [.clear, ink.opacity(0.36), ink.opacity(0.06)]),
                                                    startPoint: bounds.origin, endPoint: focus), lineWidth: 0.8)
            }
          case .physical:
            let corners = [CGPoint(x: w*0.40,y: 0), CGPoint(x: w*0.76,y: 0), CGPoint(x: w,y: h*0.25),
                           CGPoint(x: w,y: h), CGPoint(x: w*0.65,y: h)]
            for i in 1..<corners.count {
              var facet = Path()
              facet.move(to: focus)
              facet.addLine(to: corners[i-1])
              facet.addLine(to: corners[i])
              facet.closeSubpath()
              ctx.fill(facet, with: .linearGradient(Gradient(colors: [i.isMultiple(of: 2) ? .white.opacity(0.17) : .black.opacity(0.20), .clear]), startPoint: focus, endPoint: corners[i]))
            }
          case .premium:
            break
          }
        }
        if kind == .premium {
          PremiumBevel(reflection: reflection, reverse: true)
        }
        if kind != .wallet {
          Rectangle().fill(LinearGradient(colors: [Color(white: 0.10), Color(white: 0.22), Color(white: 0.08)], startPoint: .leading, endPoint: .trailing))
            .frame(height: h * 0.16).position(x: w / 2, y: h * 0.23)
        }
        VStack(alignment: .leading, spacing: 5) {
          Spacer()
          HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: h * 0.068) {
              VStack(alignment: .leading, spacing: 4) {
                Text("НОМЕР КАРТЫ").font(.system(size: 8, weight: .medium)).tracking(1.5).opacity(0.74)
                Text(number ?? "••••  ••••  ••••  " + digits)
                  .font(.system(size: w * 0.054, weight: .medium, design: .monospaced))
                  .lineLimit(1).minimumScaleFactor(0.72)
              }
              VStack(alignment: .leading, spacing: 3) {
                Text("ВЛАДЕЛЕЦ").font(.system(size: 8, weight: .medium)).tracking(1.5).opacity(0.74)
                Text(number == nil ? "••••  •••••••" : owner)
                  .font(.system(size: w * 0.036, weight: .semibold)).tracking(1.1)
              }
            }
            Spacer(minLength: 4)
            ink.mask(Image("Monogram").resizable().scaledToFit().luminanceToAlpha())
              .frame(width: h * 0.18, height: h * 0.18)
          }
        }.padding(w * 0.06).foregroundStyle(ink)
      }
    }
  }
}
