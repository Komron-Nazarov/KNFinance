//
//  CardCarousel.swift
//  KNFinance
//
//  Created by Komron Nazarov on 03/12/26.
//

import SwiftUI

enum AppTheme: String, CaseIterable {
  case system, light, dark
  var title: String {
    switch self {
    case .system: "Системная"
    case .light: "Светлая"
    case .dark: "Тёмная"
    }
  }
  var scheme: ColorScheme? {
    switch self {
    case .system: nil
    case .light: .light
    case .dark: .dark
    }
  }
}

enum Ink {
  static let background = Color(
    uiColor: UIColor {
      $0.userInterfaceStyle == .dark
        ? UIColor(red: 10 / 255, green: 10 / 255, blue: 12 / 255, alpha: 1) : .white
    })
  static let surface = Color(uiColor: .secondarySystemBackground)
  static let red = Color(red: 224 / 255, green: 0, blue: 36 / 255)
}

enum CardKind: String, CaseIterable {
  case wallet, physical, premium
  static func at(_ page: Int) -> Self {
    let count = allCases.count
    return allCases[(page % count + count) % count]
  }
  var name: String {
    switch self {
    case .wallet: "Электронная"
    case .physical: "Основная"
    case .premium: "Премиум"
    }
  }
  func glow(in scheme: ColorScheme, locked: Bool) -> Color {
    if locked { return .gray }
    switch self {
    case .wallet:
      return scheme == .dark
        ? Color(red: 0.74, green: 0.82, blue: 0.96)
        : Color(red: 0.35, green: 0.43, blue: 0.55)
    case .physical: return scheme == .dark ? Color(red: 1, green: 0.16, blue: 0.27) : Ink.red
    case .premium:
      return scheme == .dark
        ? Color(red: 1, green: 0.75, blue: 0.31)
        : Color(red: 0.74, green: 0.45, blue: 0.09)
    }
  }

  func digits(_ profile: Profile) -> String {
    switch self {
    case .wallet: profile.digits
    case .physical: profile == .komron ? "1740" : "1731"
    case .premium: profile == .komron ? "9007" : "9008"
    }
  }
}

struct CardCarousel: View {
  let bank: Bank
  @Binding var page: Int
  var backVisible = false
  var open: (() -> Void)? = nil
  @Environment(\.accessibilityReduceMotion) private var reduce
  private let widthFraction: CGFloat = 0.80
  private let faceAspect: CGFloat = 1.67
  @State private var drag = CGSize.zero
  private var card: CardKind { .at(page) }

  var body: some View {
    // The clear face reserves its proportional height even inside a vertical ScrollView.
    Color.clear
      .aspectRatio(faceAspect / widthFraction, contentMode: .fit)
      .padding(.vertical, 39.5)
      .overlay {
        GeometryReader { geometry in
          let width = geometry.size.width
          let cardWidth = width * widthFraction
          let height = cardWidth / faceAspect
          let step = cardWidth + width * 0.04 + 9
          let sliding = abs(drag.width) > abs(drag.height) * 1.4 && abs(drag.width) > 18
          let travel = sliding ? min(step, max(-step, drag.width - copysign(18, drag.width))) : 0
          ZStack {
            ForEach(Array((page - 2)...(page + 2)), id: \.self) { index in
              let kind = CardKind.at(index)
              let active = index == page
              let x = reduce || !active ? 0 : min(1, max(-1, drag.width / 65))
              let y = reduce || !active ? 0 : min(1, max(-1, drag.height / 65))
              CardDisplay(
                kind: kind, digits: kind.digits(bank.profile), locked: bank.isLocked(kind),
                selected: active, flipped: active && backVisible, owner: bank.profile.name,
                tiltX: x, tiltY: y, height: height
              )
              .frame(width: cardWidth)
              .scaleEffect(active ? 1 : 0.94)
              .offset(x: CGFloat(index - page) * step + travel)
            }
          }.frame(width: width, height: geometry.size.height)
            .clipped()
            .overlay {
              CardTouchSurface(
                onTap: { point in
                  if point.x < width * 0.10 {
                    change(-1)
                  } else if point.x > width * 0.90 {
                    change(1)
                  } else {
                    open?()
                  }
                },
                onEnd: { delta, velocity in
                  let horizontal = abs(delta.width) > abs(delta.height) * 1.4
                  let commit =
                    abs(delta.width) > width * 0.19
                    || (abs(velocity) > 520 && abs(delta.width) > 24)
                  change(horizontal && commit ? (delta.width < 0 ? 1 : -1) : 0)
                }, onDrag: { drag = $0 })
            }
        }
      }
      .accessibilityElement(children: .ignore)
      .accessibilityLabel(
        (backVisible ? "Оборот карты, " : "Детали карты, ") + card.name + ", "
          + card.digits(bank.profile)
          + (bank.isLocked(card) ? ", карта заблокирована" : ", карта активна")
      )
      .accessibilityIdentifier("cardCarousel")
      .accessibilityAddTraits(open == nil ? [] : .isButton)
      .accessibilityAction { open?() }
      .accessibilityAdjustableAction { direction in
        switch direction {
        case .increment: change(1)
        case .decrement: change(-1)
        @unknown default: break
        }
      }
  }
  private func change(_ direction: Int) {
    withAnimation(reduce ? nil : .snappy(duration: 0.3)) {
      page += direction
      drag = .zero
    }
  }
}

private struct CardDisplay: View {
  let kind: CardKind
  let digits: String
  let locked, selected, flipped: Bool
  let owner: String
  let tiltX, tiltY, height: CGFloat
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var sweep: CGFloat = 0
  private var glow: Color { kind.glow(in: scheme, locked: locked) }

  var body: some View {
    VStack(spacing: -3) {
      ZStack {
        CardFace(
          kind: kind, digits: digits, locked: locked, reflection: locked ? 0 : tiltX * 0.45 + sweep
        )
        .clipShape(.rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.18)))
        .background(RoundedRectangle(cornerRadius: 18).fill(glow).offset(y: 2 + abs(tiltY) * 2))
        .modifier(FlipSide(angle: flipped ? 180 : 0))
        VStack(alignment: .leading, spacing: 10) {
          if kind != .wallet { Rectangle().fill(.black.opacity(0.75)).frame(height: height * 0.19) }
          VStack(alignment: .leading, spacing: 5) {
            Text(kind.name).font(.caption.bold())
            Text("••••  " + digits).font(.title3.monospacedDigit())
            Spacer(minLength: 2)
            Text(owner).font(.headline)
            Text("KN FINANCE").font(.caption2.bold()).tracking(2)
          }.padding(.horizontal, 18)
        }.padding(.vertical, 15).frame(
          maxWidth: .infinity, maxHeight: .infinity, alignment: .leading
        )
        .foregroundStyle(kind == .premium ? Color.black : kind == .physical ? .white : .primary)
        .background(
          LinearGradient(
            colors: kind == .premium
              ? [
                Color(red: 0.97, green: 0.86, blue: 0.66),
                Color(red: 0.75, green: 0.56, blue: 0.33),
              ] : kind == .physical ? [Ink.red, .black] : [Ink.background, Ink.surface],
            startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(.rect(cornerRadius: 18))
        .modifier(FlipSide(angle: flipped ? 0 : -180))
      }
      .frame(height: height)
      .rotation3DEffect(.degrees(-tiltY * 8), axis: (1, 0, 0))
      .rotation3DEffect(.degrees(tiltX * 10), axis: (0, 1, 0))
      .zIndex(1)
      ZStack {
        Ellipse().fill(
          LinearGradient(colors: [.gray, .black, .gray], startPoint: .leading, endPoint: .trailing)
        ).offset(y: 4)
        Ellipse().fill(
          LinearGradient(
            colors: scheme == .dark
              ? [.gray, Color(white: 0.20), Color(white: 0.09)]
              : [Color(white: 0.93), Color(white: 0.76), .gray], startPoint: .topLeading,
            endPoint: .bottomTrailing))
        Ellipse().strokeBorder(Color.white.opacity(0.38))
        Ellipse().fill(.black.opacity(0.32)).scaleEffect(x: 0.64, y: 0.34).blur(radius: 3)
        if selected {
          PedestalHighlight(color: glow, tilt: tiltX, still: reduce || locked)
            .allowsHitTesting(false).accessibilityHidden(true)
        }
      }
      .background {
        if selected {
          Ellipse()
            .fill(glow.opacity(scheme == .dark ? 0.50 : 0.35))
            .scaleEffect(x: 1.12, y: 2.15)
            .blur(radius: 14)
            .offset(x: tiltX * 8, y: -6)
        }
      }
      .padding(.horizontal, 15).frame(height: 29)
      .rotation3DEffect(.degrees(-tiltY * 8), axis: (1, 0, 0))
      .rotation3DEffect(.degrees(tiltX * 7), axis: (0, 1, 0))
      .offset(x: tiltX * 3)
    }
    .onChange(of: locked) { _, now in
      sweep = 0
      if !now && !reduce {
        withAnimation(.easeOut(duration: 0.4).repeatCount(2, autoreverses: true)) { sweep = 1 }
      }
    }
  }
}

private struct PedestalHighlight: View {
  let color: Color
  let tilt: CGFloat
  let still: Bool
  @Environment(\.scenePhase) private var phase

  var body: some View {
    TimelineView(.animation(minimumInterval: 1.0 / 24, paused: still || phase != .active)) { tick in
      let cycle = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) / 6
      let center = 0.5 + (still ? 0 : 0.30 * sin(2 * .pi * cycle)) + tilt * 0.12
      let glint = LinearGradient(
        colors: [color.opacity(0.20), color, .white, color, color.opacity(0.20)],
        startPoint: UnitPoint(x: center - 0.24, y: 0.5),
        endPoint: UnitPoint(x: center + 0.24, y: 0.5))
      ZStack {
        Ellipse().strokeBorder(glint, lineWidth: 4).blur(radius: 3)
        Ellipse().strokeBorder(glint, lineWidth: 1.4)
      }
    }
  }
}

private struct FlipSide: AnimatableModifier {
  var angle: Double
  var animatableData: Double {
    get { angle }
    set { angle = newValue }
  }
  func body(content: Content) -> some View {
    content.opacity(abs(angle) < 90 ? 1 : 0)
      .rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.48)
  }
}
