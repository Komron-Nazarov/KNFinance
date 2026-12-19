//
//  CardBackdrop.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

import SwiftUI

struct CardBackdrop: View {
  let kind: CardKind
  let locked: Bool
  var isProfileHeader = false
  @Environment(\.colorScheme) private var scheme
  @Environment(\.scenePhase) private var scene
  @Environment(\.bankOffscreen) private var offscreen
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    GeometryReader { geometry in
      // The circular artwork can extend beyond the carousel without changing its layout.
      let size = geometry.size
      let height = kind == .premium ? max(size.height, size.width) : size.height
      artwork
        .frame(width: size.width, height: height)
        .position(x: size.width / 2, y: size.height / 2)
    }
    .allowsHitTesting(false).accessibilityHidden(true)
  }

  private var artwork: some View {
    TimelineView(
      .animation(minimumInterval: 1.0 / 24, paused: reduce || locked || scene != .active || offscreen)
    ) { tick in
      Canvas { context, size in
        let seconds = tick.date.timeIntervalSinceReferenceDate
        let period: TimeInterval = switch kind {
        case .wallet: 7.5
        case .physical: 5.6
        case .premium: 6.4
        }
        let cycle = reduce || locked ? 0.25 : seconds.truncatingRemainder(dividingBy: period) / period
        let angle = cycle * 2 * .pi
        let tint = kind.glow(in: scheme, locked: locked)
        let bounds = CGRect(origin: .zero, size: size)
        for side in [0.11, 0.89] where kind != .premium {
          let center = CGPoint(
            x: size.width * side, y: size.height * (0.5 + 0.15 * sin(angle + side * 4)))
          context.fill(
            Path(bounds),
            with: .radialGradient(
              Gradient(colors: [tint.opacity(scheme == .dark ? 0.49 : 0.30), .clear]),
              center: center, startRadius: 0, endRadius: max(size.width * 0.43, size.height * 0.50))
          )
        }
        switch kind {
        case .wallet:
          for i in 0..<5 {
            let drift = sin(angle + Double(i) * 0.24) * 0.105
            var ribbon = Path()
            ribbon.move(to: CGPoint(x: -8, y: size.height * (0.32 + Double(i) * 0.06 + drift)))
            ribbon.addQuadCurve(
              to: CGPoint(x: size.width + 8, y: size.height * (0.60 + drift)),
              control: CGPoint(x: size.width * 0.48, y: -size.height * (0.68 - Double(i) * 0.04)))
            context.stroke(ribbon, with: .color(tint.opacity(0.14)), lineWidth: CGFloat(6 - i))
          }
        case .physical:
          for i in 0..<3 {
            let inset = Double(i) * 0.035
            var orbit = context
            orbit.translateBy(x: size.width * (isProfileHeader ? 0.79 : 0.5), y: size.height * 0.5)
            orbit.rotate(by: .degrees(-18 + Double(i) * 13 + 12 * sin(angle + Double(i) * 0.85)))
            let radiusX = size.width * ((isProfileHeader ? 0.26 : 0.48) - inset)
            let radiusY = size.height * (0.38 + inset)
            let ring = Path(
              ellipseIn: CGRect(x: -radiusX, y: -radiusY, width: 2 * radiusX, height: 2 * radiusY))
            let ruby = Gradient(colors: [tint.opacity(0.24), tint.opacity(0.72), tint.opacity(0.24)])
            orbit.stroke(ring, with: .conicGradient(ruby, center: .zero, angle: .radians(angle)),
                         lineWidth: i == 0 ? 1.8 : 1)
          }
        case .premium:
          let bronze = locked ? Color.gray : Color(red: 0.58, green: 0.38, blue: 0.18)
          let champagne = locked ? Color.gray : Color(red: 0.96, green: 0.84, blue: 0.64)
          let center = CGPoint(x: size.width * 0.5, y: size.height * 0.5)
          let radius = size.width * 0.46
          let metal = Gradient(colors: [
            bronze.opacity(0.78), champagne, bronze.opacity(0.62),
            champagne.opacity(0.82), bronze.opacity(0.78),
          ])
          let finish = GraphicsContext.Shading.conicGradient(
            metal, center: center, angle: .radians(angle))
          for strand in 0..<6 {
            let phase = Double(strand) * .pi / 3
            var thread = Path()
            for sample in 0...180 {
              let theta = Double(sample) * .pi / 90
              let wave = 1 + 0.075 * cos(6 * theta + phase - angle)
              let point = CGPoint(
                x: center.x + radius * wave * cos(theta),
                y: center.y + radius * wave * sin(theta))
              if sample == 0 { thread.move(to: point) } else { thread.addLine(to: point) }
            }
            thread.closeSubpath()
            var layer = context
            layer.opacity = strand.isMultiple(of: 3) ? 0.94 : 0.68
            layer.stroke(thread, with: finish, lineWidth: strand.isMultiple(of: 3) ? 1.5 : 0.85)
          }
        }
      }
    }
    .mask {
      if isProfileHeader {
        LinearGradient(stops: [
          .init(color: .clear, location: 0.24),
          .init(color: .white.opacity(0.4), location: 0.54),
          .init(color: .white, location: 0.86),
        ], startPoint: .leading, endPoint: .trailing)
      } else {
        LinearGradient(stops: [
          .init(color: .clear, location: 0),
          .init(color: .white, location: kind == .premium ? 0.06 : 0.25),
          .init(color: .white, location: kind == .premium ? 0.94 : 0.72),
          .init(color: .clear, location: 1),
        ], startPoint: .top, endPoint: .bottom)
      }
    }
  }
}
