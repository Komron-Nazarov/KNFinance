////
////  CardCarousel.swift
////  KNFinance
////
////  Created by Komron Nazarov on 03/12/26.
////
//
//import SwiftUI
//
//enum AppTheme: String, CaseIterable {
//  case system, light, dark
//  var title: String {
//    switch self {
//    case .system: "Системная"
//    case .light: "Светлая"
//    case .dark: "Тёмная"
//    }
//  }
//  var scheme: ColorScheme? {
//    switch self {
//    case .system: nil
//    case .light: .light
//    case .dark: .dark
//    }
//  }
//}
//
//enum Ink {
//  static let background = Color(
//    uiColor: UIColor {
//      $0.userInterfaceStyle == .dark
//        ? UIColor(red: 10 / 255, green: 10 / 255, blue: 12 / 255, alpha: 1) : .white
//    })
//  static let surface = Color(uiColor: .secondarySystemBackground)
//  static let red = Color(red: 224 / 255, green: 0, blue: 36 / 255)
//}
//
//enum CardKind: String, CaseIterable {
//  case wallet, physical, premium
//  static func at(_ page: Int) -> Self {
//    let count = allCases.count
//    return allCases[(page % count + count) % count]
//  }
//  var name: String {
//    switch self {
//    case .wallet: "Электронная"
//    case .physical: "Основная"
//    case .premium: "Премиум"
//    }
//  }
//  func glow(in scheme: ColorScheme, locked: Bool) -> Color {
//    if locked { return .gray }
//    switch self {
//    case .wallet:
//      return scheme == .dark
//        ? Color(red: 0.74, green: 0.82, blue: 0.96)
//        : Color(red: 0.35, green: 0.43, blue: 0.55)
//    case .physical: return scheme == .dark ? Color(red: 1, green: 0.16, blue: 0.27) : Ink.red
//    case .premium:
//      return scheme == .dark
//        ? Color(red: 1, green: 0.75, blue: 0.31)
//        : Color(red: 0.74, green: 0.45, blue: 0.09)
//    }
//  }
//
//  func demoNumber(_ profile: Profile) -> String {
//    "0000  0000  0000  " + digits(profile)
//  }
//
//  func digits(_ profile: Profile) -> String {
//    switch self {
//    case .wallet: profile.digits
//    case .physical: profile == .komron ? "1740" : "1731"
//    case .premium: profile == .komron ? "9007" : "9008"
//    }
//  }
//}
//
//struct CardCarousel: View {
//  let bank: Bank
//  @Binding var page: Int
//  var backVisible = false
//  var revealDetails = false
//  var open: (() -> Void)? = nil
//  @Environment(\.accessibilityReduceMotion) private var reduce
//  private let widthFraction: CGFloat = 0.80
//  private let faceAspect: CGFloat = 1.67
//  @State private var drag = CGSize.zero
//  private var card: CardKind { .at(page) }
//
//  var body: some View {
//    // The clear face reserves its proportional height even inside a vertical ScrollView.
//    Color.clear
//      .aspectRatio(faceAspect / widthFraction, contentMode: .fit)
//      .padding(.vertical, 39.5)
//      .overlay {
//        GeometryReader { geometry in
//          let width = geometry.size.width
//          let cardWidth = width * widthFraction
//          let height = cardWidth / faceAspect
//          let step = cardWidth + width * 0.04 + 9
//          let sliding = abs(drag.width) > abs(drag.height) * 1.4 && abs(drag.width) > 18
//          let travel = sliding ? min(step, max(-step, drag.width - copysign(18, drag.width))) : 0
//          ZStack {
//            ForEach(Array((page - 2)...(page + 2)), id: \.self) { index in
//              let kind = CardKind.at(index)
//              let active = index == page
//              let x = reduce || !active ? 0 : min(1, max(-1, drag.width / 65))
//              let y = reduce || !active ? 0 : min(1, max(-1, drag.height / 65))
//              CardDisplay(
//                kind: kind, digits: kind.digits(bank.profile), locked: bank.isLocked(kind),
//                selected: active, flipped: active && backVisible, owner: bank.profile.cardholder, number: active && revealDetails ? kind.demoNumber(bank.profile) : nil,
//                tiltX: x, tiltY: y, height: height
//              )
//              .frame(width: cardWidth)
//              .scaleEffect(active ? 1 : 0.94)
//              .offset(x: CGFloat(index - page) * step + travel)
//            }
//          }.frame(width: width, height: geometry.size.height)
//            .clipShape(Rectangle().inset(by: 0).size(width: width, height: geometry.size.height + height).offset(y: -height / 2))
//            .overlay {
//              CardTouchSurface(
//                onTap: { point in
//                  if point.x < width * 0.10 {
//                    change(-1)
//                  } else if point.x > width * 0.90 {
//                    change(1)
//                  } else {
//                    open?()
//                  }
//                },
//                onEnd: { delta, velocity in
//                  let horizontal = abs(delta.width) > abs(delta.height) * 1.4
//                  let commit =
//                    abs(delta.width) > width * 0.19
//                    || (abs(velocity) > 520 && abs(delta.width) > 24)
//                  change(horizontal && commit ? (delta.width < 0 ? 1 : -1) : 0)
//                }, onDrag: { drag = $0 })
//            }
//        }
//      }
//      .accessibilityElement(children: .ignore)
//      .accessibilityLabel(
//        (backVisible ? "Оборот карты, " : "Детали карты, ") + card.name + ", "
//          + card.digits(bank.profile)
//          + (bank.isLocked(card) ? ", карта заблокирована" : ", карта активна")
//      )
//      .accessibilityIdentifier("cardCarousel")
//      .accessibilityAddTraits(open == nil ? [] : .isButton)
//      .accessibilityAction { open?() }
//      .accessibilityAdjustableAction { direction in
//        switch direction {
//        case .increment: change(1)
//        case .decrement: change(-1)
//        @unknown default: break
//        }
//      }
//  }
//  private func change(_ direction: Int) {
//    withAnimation(reduce ? nil : .snappy(duration: 0.3)) {
//      page += direction
//      drag = .zero
//    }
//  }
//}
//
//private struct CardDisplay: View {
//  let kind: CardKind
//  let digits: String
//  let locked, selected, flipped: Bool
//  let owner: String
//  let number: String?
//  let tiltX, tiltY, height: CGFloat
//  @Environment(\.colorScheme) private var scheme
//  @Environment(\.accessibilityReduceMotion) private var reduce
//  @State private var sweep: CGFloat = 0
//  @State private var lockPass = false
//  private var glow: Color { kind.glow(in: scheme, locked: locked) }
//
//  private var reflection: CGFloat { locked ? 0 : tiltX * 0.45 + sweep }
//
//  var body: some View {
//    VStack(spacing: -3) {
//      TurningCard(angle: flipped ? 180 : 0) {
//        CardFace(
//          kind: kind, digits: digits, owner: owner, number: number, locked: locked, animateSurface: selected && !flipped && !locked && !reduce, reflection: reflection
//        )
//        .overlay { lockTreatment }
//        .clipShape(.rect(cornerRadius: 18))
//        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.18)))
//        .background(RoundedRectangle(cornerRadius: 18).fill(glow).offset(y: 2 + abs(tiltY) * 2))
//      } back: {
//        CardReverse(kind: kind, owner: owner, digits: digits, number: number, reflection: reflection)
//          .overlay { lockTreatment }
//          .clipShape(.rect(cornerRadius: 18))
//
//      }
//      .animation(reduce ? nil : .timingCurve(0.40, 0.04, 0.23, 1, duration: 0.88), value: flipped)
//      .frame(height: height)
//      .rotation3DEffect(.degrees(-tiltY * 8), axis: (1, 0, 0))
//      .rotation3DEffect(.degrees(tiltX * 10), axis: (0, 1, 0))
//      .zIndex(1)
//      ZStack {
//        Ellipse().fill(
//          LinearGradient(colors: [.gray, .black, .gray], startPoint: .leading, endPoint: .trailing)
//        ).offset(y: 4)
//        Ellipse().fill(
//          LinearGradient(
//            colors: scheme == .dark
//              ? [.gray, Color(white: 0.20), Color(white: 0.09)]
//              : [Color(white: 0.93), Color(white: 0.76), .gray], startPoint: .topLeading,
//            endPoint: .bottomTrailing))
//        Ellipse().strokeBorder(Color.white.opacity(0.38))
//        Ellipse().fill(.black.opacity(0.32)).scaleEffect(x: 0.64, y: 0.34).blur(radius: 3)
//        if selected {
//          PedestalHighlight(color: glow, tilt: tiltX, still: reduce || locked)
//            .allowsHitTesting(false).accessibilityHidden(true)
//        }
//      }
//      .background {
//        if selected {
//          Ellipse()
//            .fill(glow.opacity(scheme == .dark ? 0.50 : 0.35))
//            .scaleEffect(x: 1.12, y: 2.15)
//            .blur(radius: 14)
//            .offset(x: tiltX * 8, y: -6)
//        }
//      }
//      .padding(.horizontal, 15).frame(height: 29)
//      .rotation3DEffect(.degrees(-tiltY * 8), axis: (1, 0, 0))
//      .rotation3DEffect(.degrees(tiltX * 7), axis: (0, 1, 0))
//      .offset(x: tiltX * 3)
//    }
//    .task(id: locked) {
//      if locked && selected && !reduce {
//        lockPass = false
//        do { try await Task.sleep(for: .milliseconds(25)) } catch { return }
//        withAnimation(.easeInOut(duration: 0.54)) { lockPass = true }
//      } else {
//        lockPass = false
//      }
//    }
//    .onChange(of: locked) { _, now in
//      sweep = 0
//      if !now && !reduce {
//        withAnimation(.easeOut(duration: 0.4).repeatCount(2, autoreverses: true)) { sweep = 1 }
//      }
//    }
//  }
//
//  private var lockTreatment: some View {
//    ZStack {
//      if selected && locked {
//        Rectangle().fill(.black.opacity(0.24))
//          .overlay {
//            RoundedRectangle(cornerRadius: 18)
//              .strokeBorder(.white.opacity(0.32), lineWidth: 1)
//          }
//        if !reduce {
//          GeometryReader { geometry in
//            let width = geometry.size.width
//            LinearGradient(colors: [.clear, .white.opacity(0.30), .clear],
//                           startPoint: .leading, endPoint: .trailing)
//              .frame(width: width * 0.34, height: geometry.size.height * 1.6)
//              .rotationEffect(.degrees(24))
//              .position(x: width * (lockPass ? 1.5 : -0.5), y: geometry.size.height / 2)
//          }
//        }
//        Label("Заблокирована", systemImage: "lock.fill")
//          .font(.caption.weight(.semibold))
//          .foregroundStyle(.white)
//          .padding(.horizontal, 12).padding(.vertical, 7)
//          .background(.black.opacity(0.78), in: Capsule())
//          .overlay { Capsule().strokeBorder(.white.opacity(0.23)) }
//          .transition(reduce ? .identity : .scale(scale: 0.88).combined(with: .opacity))
//      }
//    }
//    .animation(reduce ? nil : .smooth(duration: 0.28), value: locked)
//    .allowsHitTesting(false)
//    .accessibilityHidden(true)
//  }
//
//}
//
//private struct PedestalHighlight: View {
//  let color: Color
//  let tilt: CGFloat
//  let still: Bool
//  @Environment(\.scenePhase) private var phase
//
//  var body: some View {
//    TimelineView(.animation(minimumInterval: 1.0 / 24, paused: still || phase != .active)) { tick in
//      let cycle = tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 6) / 6
//      let center = 0.5 + (still ? 0 : 0.30 * sin(2 * .pi * cycle)) + tilt * 0.12
//      let glint = LinearGradient(
//        colors: [color.opacity(0.20), color, .white, color, color.opacity(0.20)],
//        startPoint: UnitPoint(x: center - 0.24, y: 0.5),
//        endPoint: UnitPoint(x: center + 0.24, y: 0.5))
//      ZStack {
//        Ellipse().strokeBorder(glint, lineWidth: 4).blur(radius: 3)
//        Ellipse().strokeBorder(glint, lineWidth: 1.4)
//      }
//    }
//  }
//}
//
//private struct TurningCard<Front: View, Back: View>: View, Animatable {
//  var angle: Double
//  @ViewBuilder let front: () -> Front
//  @ViewBuilder let back: () -> Back
//  var animatableData: Double {
//    get { angle }
//    set { angle = newValue }
//  }
//  var body: some View {
//    let lift = sin(angle * .pi / 180)
//    ZStack {
//      front().opacity(angle < 90 ? 1 : 0)
//      back().scaleEffect(x: -1, y: 1).opacity(angle >= 90 ? 1 : 0)
//    }
//    .brightness(-0.18 * lift)
//    .rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.28)
//    .scaleEffect(1 + 0.045 * lift)
//    .offset(y: -7 * lift)
//  }
//}
//
//  CardCarousel.swift
//  KNFinance
//
//  Created by Komron Nazarov on 03/12/26.
//

import CoreMotion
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

  func demoNumber(_ profile: Profile) -> String {
    "0000  0000  0000  " + digits(profile)
  }

  func digits(_ profile: Profile) -> String {
    switch self {
    case .wallet: profile.digits
    case .physical: profile == .komron ? "1740" : "1731"
    case .premium: profile == .komron ? "9007" : "9008"
    }
  }
}

/// Наклон карты от гироскопа. Значения x и y лежат в диапазоне -1...1.
/// В симуляторе гироскопа нет, поэтому там карта плавно качается сама.
@MainActor
@Observable
final class TiltMotion {
  var x: CGFloat = 0
  var y: CGFloat = 0
  @ObservationIgnored private let manager = CMMotionManager()
  @ObservationIgnored private var timer: Timer?
  @ObservationIgnored private var running = false
  @ObservationIgnored private var base: (roll: Double, pitch: Double)?
  @ObservationIgnored private var startedAt = Date()

  func start() {
    guard !running else { return }
    running = true
    base = nil
    if manager.isDeviceMotionAvailable {
      manager.deviceMotionUpdateInterval = 1.0 / 30
      manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
        guard let motion else { return }
        let roll = motion.attitude.roll
        let pitch = motion.attitude.pitch
        MainActor.assumeIsolated { self?.apply(roll: roll, pitch: pitch) }
      }
    } else {
      startedAt = Date()
      timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
        MainActor.assumeIsolated {
          guard let self else { return }
          let t = Date().timeIntervalSince(self.startedAt)
          self.x = CGFloat(0.75 * sin(t * 0.9))
          self.y = CGFloat(0.45 * sin(t * 0.6 + 1))
        }
      }
    }
  }

  func stop() {
    guard running else { return }
    running = false
    manager.stopDeviceMotionUpdates()
    timer?.invalidate()
    timer = nil
    x = 0
    y = 0
  }

  private func apply(roll: Double, pitch: Double) {
    if base == nil { base = (roll, pitch) }
    guard var b = base else { return }
    // Нулевая точка медленно «догоняет» положение телефона, поэтому карта сама возвращается в центр.
    b.roll += (roll - b.roll) * 0.01
    b.pitch += (pitch - b.pitch) * 0.01
    base = b
    let targetX = max(-1, min(1, (roll - b.roll) / 0.45))
    let targetY = max(-1, min(1, (pitch - b.pitch) / 0.45))
    x += (CGFloat(targetX) - x) * 0.18
    y += (CGFloat(targetY) - y) * 0.18
  }
}

struct CardCarousel: View {
  let bank: Bank
  @Binding var page: Int
  var backVisible = false
  var revealDetails = false
  var open: (() -> Void)? = nil
  @Environment(\.accessibilityReduceMotion) private var reduce
  private let widthFraction: CGFloat = 0.80
  private let faceAspect: CGFloat = 1.67
  @State private var drag = CGSize.zero
  @State private var motion = TiltMotion()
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
          let touching = drag != .zero
          ZStack {
            ForEach(Array((page - 2)...(page + 2)), id: \.self) { index in
              let kind = CardKind.at(index)
              let active = index == page
              // Пока палец на карте, наклон идёт от жеста; иначе от гироскопа.
              let x = reduce || !active ? 0 : (touching ? min(1, max(-1, drag.width / 65)) : motion.x)
              let y = reduce || !active ? 0 : (touching ? min(1, max(-1, drag.height / 65)) : motion.y)
              CardDisplay(
                kind: kind, digits: kind.digits(bank.profile), locked: bank.isLocked(kind),
                selected: active, flipped: active && backVisible, owner: bank.profile.cardholder, number: active && revealDetails ? kind.demoNumber(bank.profile) : nil,
                tiltX: x, tiltY: y, height: height
              )
              .frame(width: cardWidth)
              .scaleEffect(active ? 1 : 0.94)
              .offset(x: CGFloat(index - page) * step + travel)
            }
          }.frame(width: width, height: geometry.size.height)
            .clipShape(Rectangle().inset(by: 0).size(width: width, height: geometry.size.height + height).offset(y: -height / 2))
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
      .onAppear { if !reduce { motion.start() } }
      .onDisappear { motion.stop() }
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
  let number: String?
  let tiltX, tiltY, height: CGFloat
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var sweep: CGFloat = 0
  @State private var lockPass = false
  private var glow: Color { kind.glow(in: scheme, locked: locked) }

  private var reflection: CGFloat { locked ? 0 : tiltX * 0.45 + sweep }

  /// Блик, который скользит по поверхности карты вслед за наклоном.
  private func glare(mirrored: Bool = false) -> some View {
    // Оборот карты отзеркален (scaleEffect x: -1), поэтому для него сдвиг блика инвертируем.
    let tx = mirrored ? -tiltX : tiltX
    return GeometryReader { geometry in
      let size = geometry.size
      ZStack {
        RadialGradient(
          colors: [.white.opacity(scheme == .dark ? 0.34 : 0.42), .white.opacity(0.08), .clear],
          center: UnitPoint(x: 0.5 + tx * 0.55, y: 0.38 - tiltY * 0.45),
          startRadius: 0, endRadius: size.width * 0.5)
        LinearGradient(
          colors: [.clear, .white.opacity(0.20), .clear],
          startPoint: UnitPoint(x: 0.30 + tx * 0.50, y: 0),
          endPoint: UnitPoint(x: 0.62 + tx * 0.50, y: 1))
      }
      .blendMode(.plusLighter)
    }
    .opacity(locked || !selected || reduce ? 0 : glareStrength)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
  }

  /// Яркость блика: 0 — выключен, 1 — как было в первой версии. Меняй под вкус.
  private let glareStrength: Double = 0.3

  var body: some View {
    VStack(spacing: -3) {
      TurningCard(angle: flipped ? 180 : 0) {
        CardFace(
          kind: kind, digits: digits, owner: owner, number: number, locked: locked, animateSurface: selected && !flipped && !locked && !reduce, reflection: reflection
        )
        .overlay { glare() }
        .overlay { lockTreatment }
        .clipShape(.rect(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(.primary.opacity(0.18)))
        .background(RoundedRectangle(cornerRadius: 18).fill(glow).offset(y: 2 + abs(tiltY) * 2))
      } back: {
        CardReverse(kind: kind, owner: owner, digits: digits, number: number, reflection: reflection)
          .overlay { glare(mirrored: true) }
          .overlay { lockTreatment }
          .clipShape(.rect(cornerRadius: 18))

      }
      .animation(reduce ? nil : .timingCurve(0.40, 0.04, 0.23, 1, duration: 0.88), value: flipped)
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
    .task(id: locked) {
      if locked && selected && !reduce {
        lockPass = false
        do { try await Task.sleep(for: .milliseconds(25)) } catch { return }
        withAnimation(.easeInOut(duration: 0.54)) { lockPass = true }
      } else {
        lockPass = false
      }
    }
    .onChange(of: locked) { _, now in
      sweep = 0
      if !now && !reduce {
        withAnimation(.easeOut(duration: 0.4).repeatCount(2, autoreverses: true)) { sweep = 1 }
      }
    }
  }

  private var lockTreatment: some View {
    ZStack {
      if selected && locked {
        Rectangle().fill(.black.opacity(0.24))
          .overlay {
            RoundedRectangle(cornerRadius: 18)
              .strokeBorder(.white.opacity(0.32), lineWidth: 1)
          }
        if !reduce {
          GeometryReader { geometry in
            let width = geometry.size.width
            LinearGradient(colors: [.clear, .white.opacity(0.30), .clear],
                           startPoint: .leading, endPoint: .trailing)
              .frame(width: width * 0.34, height: geometry.size.height * 1.6)
              .rotationEffect(.degrees(24))
              .position(x: width * (lockPass ? 1.5 : -0.5), y: geometry.size.height / 2)
          }
        }
        Label("Заблокирована", systemImage: "lock.fill")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.white)
          .padding(.horizontal, 12).padding(.vertical, 7)
          .background(.black.opacity(0.78), in: Capsule())
          .overlay { Capsule().strokeBorder(.white.opacity(0.23)) }
          .transition(reduce ? .identity : .scale(scale: 0.88).combined(with: .opacity))
      }
    }
    .animation(reduce ? nil : .smooth(duration: 0.28), value: locked)
    .allowsHitTesting(false)
    .accessibilityHidden(true)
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

private struct TurningCard<Front: View, Back: View>: View, Animatable {
  var angle: Double
  @ViewBuilder let front: () -> Front
  @ViewBuilder let back: () -> Back
  var animatableData: Double {
    get { angle }
    set { angle = newValue }
  }
  var body: some View {
    let lift = sin(angle * .pi / 180)
    ZStack {
      front().opacity(angle < 90 ? 1 : 0)
      back().scaleEffect(x: -1, y: 1).opacity(angle >= 90 ? 1 : 0)
    }
    .brightness(-0.18 * lift)
    .rotation3DEffect(.degrees(angle), axis: (0, 1, 0), perspective: 0.28)
    .scaleEffect(1 + 0.045 * lift)
    .offset(y: -7 * lift)
  }
}
