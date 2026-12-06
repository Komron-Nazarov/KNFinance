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
  @Environment(\.colorScheme) private var scheme
  @Environment(\.scenePhase) private var scene
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    TimelineView(
      .animation(minimumInterval: 1.0 / 24, paused: reduce || locked || scene != .active)
    ) { tick in
      Canvas { context, size in
        let seconds = tick.date.timeIntervalSinceReferenceDate
        let cycle = reduce || locked ? 0.25 : seconds.truncatingRemainder(dividingBy: 12) / 12
        let angle = cycle * 2 * .pi
        let tint = kind.glow(in: scheme, locked: locked)
        let bounds = CGRect(origin: .zero, size: size)
        for side in [0.11, 0.89] {
          let center = CGPoint(
            x: size.width * side, y: size.height * (0.5 + 0.12 * sin(angle + side * 4)))
          context.fill(
            Path(bounds),
            with: .radialGradient(
              Gradient(colors: [tint.opacity(scheme == .dark ? 0.44 : 0.27), .clear]),
              center: center, startRadius: 0, endRadius: max(size.width * 0.43, size.height * 0.50))
          )
        }
        switch kind {
        case .wallet:
          for i in 0..<5 {
            let drift = sin(angle + Double(i) * 0.24) * 0.07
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
            orbit.translateBy(x: size.width * 0.5, y: size.height * 0.5)
            orbit.rotate(by: .degrees(-13 + 4 * sin(angle)))
            let radiusX = size.width * (0.48 - inset)
            let radiusY = size.height * (0.38 + inset)
            let ring = Path(
              ellipseIn: CGRect(x: -radiusX, y: -radiusY, width: 2 * radiusX, height: 2 * radiusY))
            orbit.stroke(ring, with: .color(tint.opacity(0.40 - Double(i) * 0.09)), lineWidth: 1.3)
          }
        case .premium:
          for i in 0..<85 {
            let x = Double((i * 61) % 89) / 89 + 0.009 * sin(angle + Double(i))
            let y = (Double((i * 43) % 97) / 97 + 1 - cycle).truncatingRemainder(dividingBy: 1)
            let radius = i.isMultiple(of: 5) ? 1.6 : 0.85
            let point = CGRect(
              x: size.width * x - radius, y: size.height * y - radius,
              width: 2 * radius, height: 2 * radius)
            context.fill(
              Path(ellipseIn: point),
              with: .color(tint.opacity(0.57 + 0.27 * sin(angle + Double(i)))))
          }
        }
      }
    }
    .mask(
      LinearGradient(
        stops: [
          .init(color: .clear, location: 0), .init(color: .white, location: 0.25),
          .init(color: .white, location: 0.72), .init(color: .clear, location: 1),
        ],
        startPoint: .top, endPoint: .bottom)
    )
    .allowsHitTesting(false).accessibilityHidden(true)
  }
}
