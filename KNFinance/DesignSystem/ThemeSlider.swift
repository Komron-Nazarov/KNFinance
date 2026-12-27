//
//  ThemeSlider.swift
//  KNFinance
//
//  Ползунок «солнце — луна» на главной: переключает светлую и тёмную тему касанием или движением.
//

import SwiftUI
import UIKit

struct ThemeSlider: View {
  let isDark: Bool
  let change: (Bool) -> Void
  /// Положение ручки, пока её ведут пальцем.
  @State private var drag: CGFloat?
  @Environment(\.accessibilityReduceMotion) private var reduce

  private static let size = CGSize(width: 62, height: 34)
  private static let knob: CGFloat = 28
  private static let inset: CGFloat = 3
  private static let travel = size.width - knob - inset * 2

  private var rest: CGFloat { isDark ? Self.travel : 0 }

  var body: some View {
    ZStack(alignment: .leading) {
      Capsule().fill(Ink.raised)
        .overlay(Capsule().strokeBorder(Ink.hairline, lineWidth: 0.75))
      HStack(spacing: 0) {
        icon("sun.max.fill")
        Spacer(minLength: 0)
        icon("moon.fill")
      }
      .foregroundStyle(Ink.secondary)
      .padding(.horizontal, Self.inset)
      Circle().fill(Ink.heroText)
        .overlay {
          Image(systemName: isDark ? "moon.fill" : "sun.max.fill")
            .font(.system(size: 13, weight: .semibold)).foregroundStyle(Ink.heroInverse)
        }
        .frame(width: Self.knob, height: Self.knob)
        .offset(x: Self.inset + (drag ?? rest))
    }
    .frame(width: Self.size.width, height: Self.size.height)
    .animation(reduce ? nil : .snappy(duration: 0.25), value: isDark)
    .frame(minHeight: 44)
    .contentShape(Rectangle())
    .onTapGesture { change(!isDark) }
    .highPriorityGesture(
      DragGesture(minimumDistance: 6)
        .onChanged { drag = min(Self.travel, max(0, rest + $0.translation.width)) }
        .onEnded { _ in
          let dark = (drag ?? rest) > Self.travel / 2
          withAnimation(reduce ? nil : .snappy(duration: 0.25)) { drag = nil }
          if dark != isDark { change(dark) }
        }
    )
    .sensoryFeedback(.selection, trigger: isDark)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Тёмная тема")
    .accessibilityValue(isDark ? "Включена" : "Выключена")
    .accessibilityAddTraits(.isToggle)
    .accessibilityAction { change(!isDark) }
    .accessibilityRespondsToUserInteraction(true)
    .accessibilityIdentifier("home.theme")
  }

  private func icon(_ name: String) -> some View {
    Image(systemName: name).font(.system(size: 12, weight: .semibold))
      .frame(width: Self.knob, height: Self.knob)
  }
}

enum ThemeFade {
  /// Плавная смена темы: снимок прежнего вида растворяется поверх нового.
  @MainActor static func run(_ change: () -> Void) {
    let window = UIApplication.shared.connectedScenes
      .compactMap { ($0 as? UIWindowScene)?.keyWindow }.first
    guard let window, let old = window.snapshotView(afterScreenUpdates: false) else {
      change()
      return
    }
    old.isUserInteractionEnabled = false
    window.addSubview(old)
    change()
    UIView.animate(withDuration: 0.35) {
      old.alpha = 0
    } completion: { _ in
      old.removeFromSuperview()
    }
  }
}
