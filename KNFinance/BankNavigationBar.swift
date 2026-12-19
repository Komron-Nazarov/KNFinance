////
////  BankNavigationBar.swift
////  KNFinance
////
////  Created by Komron Nazarov on 04/12/26.
////
//
//import SwiftUI
//
//enum BankTab: String {
//  case home = "Главная"
//  case transfers = "Переводы"
//  case history = "История"
//  case profile = "Профиль"
//  case more = "Ещё"
//
//  var symbol: String {
//    switch self {
//    case .home: "house"
//    case .transfers: "arrow.left.arrow.right"
//    case .history: "clock"
//    case .profile: "person.crop.circle"
//    case .more: "ellipsis.circle"
//    }
//  }
//}
//
//struct BankNavigationBar: View {
//  @Binding var selection: BankTab
//  let scan: () -> Void
//  @Environment(\.dynamicTypeSize) private var typeSize
//  @Environment(\.colorScheme) private var scheme
//  @Environment(\.accessibilityReduceMotion) private var reduceMotion
//  @GestureState private var finger: CGFloat?
//  private let sections: [BankTab] = [.home, .transfers, .history, .more]
//  var body: some View {
//    GeometryReader { geometry in dock(width: geometry.size.width) }
//      .frame(height: 64)
//      .padding(.top, 24)
//      .padding(.horizontal, 6).padding(.bottom, 2)
//      .buttonStyle(.plain)
//      .accessibilityElement(children: .contain).accessibilityIdentifier("bankNavigation")
//  }
//
//  private func dock(width: CGFloat) -> some View {
//    let cell = max(1, (width - 96) / 4)
//    func center(_ index: Int) -> CGFloat {
//      4 + (CGFloat(index) + 0.5) * cell + (index >= 2 ? 88 : 0)
//    }
//    func nearest(_ x: CGFloat) -> Int {
//      sections.indices.min { abs(center($0) - x) < abs(center($1) - x) } ?? 0
//    }
//    func selectUnderFinger(_ value: DragGesture.Value) {
//      guard abs(value.translation.width) > abs(value.translation.height) else { return }
//      let target = sections[nearest(value.location.x)]
//      if selection != target {
//        selection = target
//      }
//    }
//    return HStack(spacing: 0) {
//      HStack(spacing: 0) {
//        item(.home)
//        item(.transfers)
//      }.frame(maxWidth: .infinity)
//      Button(action: scan) {
//        Image(systemName: "qrcode.viewfinder")
//          .font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
//          .frame(width: 54, height: 54)
//          .background(
//            LinearGradient(
//              colors: [Ink.red, Color(red: 0.65, green: 0, blue: 0.10)],
//              startPoint: .topLeading, endPoint: .bottomTrailing),
//            in: Circle()
//          )
//          .overlay(Circle().strokeBorder(.white.opacity(0.22)))
//          .contentShape(Circle())
//      }
//      .buttonStyle(ScannerPressStyle())
//      .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
//      .offset(y: -35)
//      .frame(width: 88)
//      .accessibilityLabel("QR-сканер")
//      .accessibilityIdentifier("nav.scan")
//      HStack(spacing: 0) {
//        item(.history)
//        item(.more)
//      }.frame(maxWidth: .infinity)
//    }
//    .padding(.horizontal, 4).padding(.vertical, 5)
//    .background {
//      if width > 0, let index = sections.firstIndex(of: selection) ?? finger.map(nearest) {
//        GeometryReader { geometry in
//          Capsule().fill(Color.primary.opacity(scheme == .dark ? 0.64 : 0.46))
//            .frame(width: min(24, cell * 0.38), height: 2.5)
//            .position(
//              x: min(center(3), max(center(0), finger ?? center(index))),
//              y: geometry.size.height - 4
//            )
//            .animation(
//              reduceMotion ? nil : .interactiveSpring(response: finger == nil ? 0.39 : 0.16, dampingFraction: 0.94),
//              value: finger ?? center(index))
//        }.clipShape(DockShape()).allowsHitTesting(false)
//      }
//    }
//    .contentShape(Rectangle())
//    .highPriorityGesture(
//      DragGesture(minimumDistance: 8)
//        .updating($finger) { value, position, _ in
//          if abs(value.translation.width) > abs(value.translation.height) {
//            position = value.location.x
//          }
//        }
//        .onChanged(selectUnderFinger)
//        .onEnded(selectUnderFinger)
//    )
//    .background(.regularMaterial, in: DockShape())
//    .overlay {
//      DockShape()
//        .stroke(.primary.opacity(0.12), lineWidth: 1)
//        .allowsHitTesting(false)
//    }.shadow(color: .black.opacity(scheme == .dark ? 0.22 : 0.08), radius: 6, y: 2)
//  }
//
//  private func item(_ tab: BankTab) -> some View {
//    let selected = selection == tab
//    return Button {
//      selection = tab
//    } label: {
//      VStack(spacing: 3) {
//        Image(systemName: tab.symbol)
//          .symbolVariant(selected ? .fill : .none)
//          .font(.system(size: 18, weight: selected ? .semibold : .regular))
//        if !typeSize.isAccessibilitySize {
//          Text(tab.rawValue).font(.caption2.weight(selected ? .medium : .regular))
//            .lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 5)
//        }
//      }
//      .foregroundStyle(selected ? Color.primary : .secondary)
//      .frame(maxWidth: .infinity, minHeight: 46)
//      .contentShape(Rectangle())
//    }
//    .accessibilityLabel(tab.rawValue)
//    .accessibilityAddTraits(selected ? .isSelected : [])
//  }
//}
//
//private struct DockShape: Shape {
//  func path(in rect: CGRect) -> Path {
//    let w = rect.width
//    let h = rect.height
//    let mid = w / 2
//    let r = h / 2
//    let depth: CGFloat = 35
//    let halfWidth: CGFloat = 64
//
//    var p = Path()
//    p.move(to: CGPoint(x: r, y: 0))
//    p.addLine(to: CGPoint(x: mid - halfWidth, y: 0))
//
//    p.addCurve(
//      to: CGPoint(x: mid, y: depth),
//      control1: CGPoint(x: mid - 38, y: 0),
//      control2: CGPoint(x: mid - 30, y: depth)
//    )
//
//    p.addCurve(
//      to: CGPoint(x: mid + halfWidth, y: 0),
//      control1: CGPoint(x: mid + 30, y: depth),
//      control2: CGPoint(x: mid + 38, y: 0)
//    )
//
//    p.addLine(to: CGPoint(x: w - r, y: 0))
//    p.addArc(
//      center: CGPoint(x: w - r, y: r), radius: r,
//      startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
//    p.addLine(to: CGPoint(x: r, y: h))
//    p.addArc(
//      center: CGPoint(x: r, y: r), radius: r,
//      startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
//    p.closeSubpath()
//    return p
//
//  }
//
//}
//
//private struct ScannerPressStyle: ButtonStyle {
//  @Environment(\.accessibilityReduceMotion) private var reduceMotion
//
//  func makeBody(configuration: Configuration) -> some View {
//    configuration.label
//      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.93 : 1)
//      .opacity(configuration.isPressed ? 0.88 : 1)
//      .animation(
//        reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.78),
//        value: configuration.isPressed
//      )
//  }
//
//}
//
//  BankNavigationBar.swift
//  KNFinance
//
//  Created by Komron Nazarov on 04/12/26.
//

import SwiftUI

enum BankTab: String {
  case home = "Главная"
  case transfers = "Переводы"
  case history = "История"
  case profile = "Профиль"
  case more = "Ещё"

  var symbol: String {
    switch self {
    case .home: "house"
    case .transfers: "arrow.left.arrow.right"
    case .history: "clock"
    case .profile: "person.crop.circle"
    case .more: "ellipsis.circle"
    }
  }
}

struct BankNavigationBar: View {
  @Binding var selection: BankTab
  let scan: () -> Void
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.colorScheme) private var scheme
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @GestureState private var finger: CGFloat?
  private let sections: [BankTab] = [.home, .transfers, .history, .more]
  var body: some View {
    GeometryReader { geometry in dock(width: geometry.size.width) }
      .frame(height: 64)
      .padding(.top, 24)
      .padding(.horizontal, 6).padding(.bottom, 2)
      .buttonStyle(.plain)
      .accessibilityElement(children: .contain).accessibilityIdentifier("bankNavigation")
  }

  private func dock(width: CGFloat) -> some View {
    let cell = max(1, (width - 96) / 4)
    func center(_ index: Int) -> CGFloat {
      4 + (CGFloat(index) + 0.5) * cell + (index >= 2 ? 88 : 0)
    }
    func nearest(_ x: CGFloat) -> Int {
      sections.indices.min { abs(center($0) - x) < abs(center($1) - x) } ?? 0
    }
    func selectUnderFinger(_ value: DragGesture.Value) {
      guard abs(value.translation.width) > abs(value.translation.height) else { return }
      let target = sections[nearest(value.location.x)]
      if selection != target {
        selection = target
      }
    }
    return HStack(spacing: 0) {
      HStack(spacing: 0) {
        item(.home)
        item(.transfers)
      }.frame(maxWidth: .infinity)
      Button(action: scan) {
        Image(systemName: "qrcode.viewfinder")
          .font(.system(size: 30, weight: .semibold)).foregroundStyle(.white)
          .frame(width: 54, height: 54)
          .background(
            LinearGradient(
              colors: [Ink.red, Color(red: 0.65, green: 0, blue: 0.10)],
              startPoint: .topLeading, endPoint: .bottomTrailing),
            in: Circle()
          )
          .overlay(Circle().strokeBorder(.white.opacity(0.22)))
          .contentShape(Circle())
      }
      .buttonStyle(ScannerPressStyle())
      .shadow(color: .black.opacity(0.18), radius: 4, y: 3)
      .offset(y: -35)
      .frame(width: 88)
      .accessibilityLabel("QR-сканер")
      .accessibilityIdentifier("nav.scan")
      HStack(spacing: 0) {
        item(.history)
        item(.more)
      }.frame(maxWidth: .infinity)
    }
    .padding(.horizontal, 4).padding(.vertical, 5)
    .background {
      if width > 0, let index = sections.firstIndex(of: selection) ?? finger.map(nearest) {
        GeometryReader { geometry in
          Capsule().fill(Color.primary.opacity(scheme == .dark ? 0.64 : 0.46))
            .frame(width: min(24, cell * 0.38), height: 2.5)
            .position(
              x: min(center(3), max(center(0), finger ?? center(index))),
              y: geometry.size.height - 4
            )
            .animation(
              reduceMotion ? nil : .interactiveSpring(response: finger == nil ? 0.39 : 0.16, dampingFraction: 0.94),
              value: finger ?? center(index))
        }.clipShape(DockShape()).allowsHitTesting(false)
      }
    }
    .contentShape(Rectangle())
    .highPriorityGesture(
      DragGesture(minimumDistance: 8)
        .updating($finger) { value, position, _ in
          if abs(value.translation.width) > abs(value.translation.height) {
            position = value.location.x
          }
        }
        .onChanged(selectUnderFinger)
        .onEnded(selectUnderFinger)
    )
    .background(.regularMaterial, in: DockShape())
    .overlay {
      DockShape()
        .stroke(.primary.opacity(0.12), lineWidth: 1)
        .allowsHitTesting(false)
    }.shadow(color: .black.opacity(scheme == .dark ? 0.22 : 0.08), radius: 6, y: 2)
  }

  private func item(_ tab: BankTab) -> some View {
    let selected = selection == tab
    return Button {
      selection = tab
    } label: {
      VStack(spacing: 3) {
        Image(systemName: tab.symbol)
          .symbolVariant(selected ? .fill : .none)
          .font(.system(size: 18, weight: selected ? .semibold : .regular))
          // Фиксированная высота: у SF-символов разная высота, из-за этого подписи "плавали".
          .frame(height: 22)
        if !typeSize.isAccessibilitySize {
          Text(tab.rawValue).font(.caption2.weight(selected ? .medium : .regular))
            .lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 5)
        }
      }
      .foregroundStyle(selected ? Color.primary : .secondary)
      .frame(maxWidth: .infinity, minHeight: 46)
      .contentShape(Rectangle())
    }
    .accessibilityLabel(tab.rawValue)
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

private struct DockShape: Shape {
  func path(in rect: CGRect) -> Path {
    let w = rect.width
    let h = rect.height
    let mid = w / 2
    let r = h / 2
    let depth: CGFloat = 35
    let halfWidth: CGFloat = 64

    var p = Path()
    p.move(to: CGPoint(x: r, y: 0))
    p.addLine(to: CGPoint(x: mid - halfWidth, y: 0))

    p.addCurve(
      to: CGPoint(x: mid, y: depth),
      control1: CGPoint(x: mid - 38, y: 0),
      control2: CGPoint(x: mid - 30, y: depth)
    )

    p.addCurve(
      to: CGPoint(x: mid + halfWidth, y: 0),
      control1: CGPoint(x: mid + 30, y: depth),
      control2: CGPoint(x: mid + 38, y: 0)
    )

    p.addLine(to: CGPoint(x: w - r, y: 0))
    p.addArc(
      center: CGPoint(x: w - r, y: r), radius: r,
      startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
    p.addLine(to: CGPoint(x: r, y: h))
    p.addArc(
      center: CGPoint(x: r, y: r), radius: r,
      startAngle: .degrees(90), endAngle: .degrees(270), clockwise: false)
    p.closeSubpath()
    return p

  }

}

private struct ScannerPressStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.93 : 1)
      .opacity(configuration.isPressed ? 0.88 : 1)
      .animation(
        reduceMotion ? nil : .spring(response: 0.24, dampingFraction: 0.78),
        value: configuration.isPressed
      )
  }

}
