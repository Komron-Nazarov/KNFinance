//
//  Components.swift
//  KNFinance
//
//  Общие элементы интерфейса.
//

import SwiftUI

/// Общий стиль нажатия: лёгкое «проседание» и затухание для отключённых кнопок.
struct PressScaleStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
      .opacity(!isEnabled ? 0.5 : (configuration.isPressed ? 0.9 : 1))
      .animation(
        reduceMotion ? nil : .spring(response: 0.2, dampingFraction: 0.72),
        value: configuration.isPressed)
  }
}

extension View {
  /// Главная кнопка: красная капсула с мягким свечением.
  func primaryAction() -> some View {
    self.font(.headline).foregroundStyle(.white).frame(maxWidth: .infinity)
      .padding(.vertical, 16)
      .background {
        Capsule().fill(Ink.action)
          .overlay(Capsule().strokeBorder(.white.opacity(0.16), lineWidth: 0.5))
      }
      .shadow(color: Ink.red.opacity(0.32), radius: 14, y: 6)
  }

  /// Карточка: поверхность, скругление и тонкая обводка.
  func card(_ radius: CGFloat = Radius.panel, padding: CGFloat? = nil) -> some View {
    self.padding(padding ?? 0)
      .background {
        RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Ink.surface)
          .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous)
            .strokeBorder(Ink.hairline, lineWidth: 0.5))
      }
  }

  /// Вторичная кнопка-капсула.
  func secondaryAction() -> some View {
    self.font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
      .background(Ink.raised, in: Capsule())
      .overlay(Capsule().strokeBorder(Ink.hairline, lineWidth: 0.5))
  }

  func bankEntrance(when ready: Bool = true, delay: Double = 0) -> some View {
    modifier(BankEntrance(ready: ready, delay: delay))
  }
}

/// Монохромный значок в круге: глиф бренда на приподнятой поверхности.
struct GlyphBadge: View {
  let symbol: String
  var size: CGFloat = 40
  var tint: Color = .primary
  var filled = false

  var body: some View {
    Image(systemName: symbol)
      .font(.system(size: size * 0.38, weight: .semibold))
      .foregroundStyle(filled ? Color.white : tint)
      .frame(width: size, height: size)
      .background {
        Circle().fill(filled ? AnyShapeStyle(Ink.red.gradient) : AnyShapeStyle(Ink.raised))
          .overlay(Circle().strokeBorder(Ink.hairline, lineWidth: 0.5))
      }
      .accessibilityHidden(true)
  }
}

/// Подпись автора на заставке и экране PIN-кода.
struct AuthorLine: View {
  var body: some View {
    Text("by Komron Nazarov").font(.footnote.weight(.medium)).tracking(0.6)
      .foregroundStyle(Ink.secondary)
  }
}

/// Заголовок раздела: строчный, с разрядкой, как на гравировке карты.
struct SectionTitle: View {
  let text: String
  init(_ text: String) { self.text = text }
  var body: some View {
    Text(text.uppercased())
      .font(.caption.weight(.semibold)).tracking(1.6)
      .foregroundStyle(Ink.secondary)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 4)
  }
}

/// Кнопка «Назад» для панели навигации. Размер и круглую форму задаёт система,
/// поэтому она совпадает с системной стрелкой на вложенных страницах.
struct BankBackButton: View {
  let title: String
  /// Закрывает лист: срабатывает и клавиша Esc.
  var closes = true
  let action: () -> Void

  var body: some View {
    Button(title, systemImage: "chevron.left", action: action).labelStyle(.iconOnly)
      .keyboardShortcut(closes ? KeyboardShortcut.cancelAction : nil)
  }
}

private struct BankEntrance: ViewModifier {
  let ready: Bool
  let delay: Double
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var appeared = false

  func body(content: Content) -> some View {
    let visible = reduce || (ready && appeared)
    content
      .opacity(visible ? 1 : 0)
      .offset(y: visible ? 0 : 8)
      .blur(radius: visible ? 0 : 3)
      .animation(reduce ? nil : .snappy(duration: 0.3).delay(delay * 0.6), value: visible)
      .onAppear { appeared = true }
  }
}

/// Нажатие с объёмом: кнопка слегка «утапливается» и наклоняется к пользователю.
struct Depth3DStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduce
  var tilt: Double = 14

  func makeBody(configuration: Configuration) -> some View {
    let down = configuration.isPressed && !reduce
    configuration.label
      .scaleEffect(down ? 0.95 : 1)
      .rotation3DEffect(.degrees(down ? tilt : 0), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
      .brightness(down ? -0.03 : 0)
      .animation(.spring(response: 0.22, dampingFraction: 0.62), value: down)
  }
}

/// Живой объём: карточка медленно «дышит» в пространстве, по ней скользит блик.
/// Анимация бесконечная и выполняется системой без перерисовки содержимого,
/// жесты не перехватываются.
private struct Float3D: ViewModifier {
  var amplitude: Double
  var radius: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduce
  @State private var phase = false

  func body(content: Content) -> some View {
    content
      .overlay {
        LinearGradient(colors: [.clear, .white.opacity(0.08), .clear],
                       startPoint: phase ? .topLeading : .top, endPoint: phase ? .trailing : .bottomTrailing)
          .clipShape(.rect(cornerRadius: radius, style: .continuous))
          .allowsHitTesting(false)
      }
      .rotation3DEffect(.degrees(phase ? amplitude : -amplitude), axis: (x: 1, y: 0.6, z: 0), perspective: 0.5)
      .onAppear {
        guard !reduce else { return }
        withAnimation(.easeInOut(duration: 4.5).repeatForever(autoreverses: true)) { phase = true }
      }
  }
}

extension View {
  /// Медленное покачивание в 3D с бликом — для витринных карточек.
  func float3D(amplitude: Double = 2.5, radius: CGFloat = 26) -> some View {
    modifier(Float3D(amplitude: amplitude, radius: radius))
  }

  /// Элементы списка разворачиваются в пространстве при входе и выходе из экрана.
  func depthScroll() -> some View {
    modifier(DepthScroll())
  }

  /// Формы и списки на фоне приложения вместо системного серого.
  func bankForm() -> some View {
    scrollContentBackground(.hidden).background(Ink.background)
  }
}

private struct DepthScroll: ViewModifier {
  @Environment(\.accessibilityReduceMotion) private var reduce

  @ViewBuilder func body(content: Content) -> some View {
    if reduce {
      content
    } else {
      content.scrollTransition(.interactive, axis: .vertical) { view, phase in
        view
          .rotation3DEffect(.degrees(phase.value * -22), axis: (x: 1, y: 0, z: 0),
                            anchor: phase.value < 0 ? .bottom : .top, perspective: 0.5)
          .scaleEffect(1 - abs(phase.value) * 0.06)
          .opacity(1 - abs(phase.value) * 0.35)
      }
    }
  }
}

extension EnvironmentValues {
  /// Экран не виден (другая вкладка): фоновые анимации карт ставятся на паузу ради скорости и батареи.
  @Entry var bankOffscreen = false
  /// Баланс скрыт «глазом» или встряхиванием: вместе с ним скрываются остатки, траты и суммы операций.
  @Entry var hidesAmounts = false
}

/// Фирменный значок как у поставщиков в «Платежах»: графитовая подложка,
/// белый символ (или буква поставщика) и тонкая платиновая грань.
struct MarkBadge: View {
  let symbol: String
  /// Буквенный знак вместо символа.
  var mark: String? = nil
  var size: CGFloat = 40
  var round = false
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let dark = scheme == .dark
    // В светлой теме — светлая «фарфоровая» подложка с тёмным символом, в тёмной — графит.
    let fill = LinearGradient(colors: dark ? [Color(white: 0.22), Color(white: 0.07)]
                                           : [.white, Color(white: 0.9)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    let edge = LinearGradient(colors: dark ? [Ink.platinum.opacity(0.9), Ink.platinum.opacity(0.15)]
                                           : [Color.black.opacity(0.14), Color.black.opacity(0.04)],
                              startPoint: .topLeading, endPoint: .bottomTrailing)
    Group {
      if let mark {
        Text(mark).font(.system(size: size * 0.42, weight: .bold, design: .rounded))
      } else {
        Image(systemName: symbol).font(.system(size: size * 0.4, weight: .semibold))
      }
    }
      .foregroundStyle(dark ? Color.white : Color(white: 0.12))
      .frame(width: size, height: size)
      .background {
        if round {
          Circle().fill(fill).overlay(Circle().strokeBorder(edge, lineWidth: 0.8))
        } else {
          let shape = RoundedRectangle(cornerRadius: size * 0.32, style: .continuous)
          shape.fill(fill).overlay(shape.strokeBorder(edge, lineWidth: 0.8))
        }
      }
      .accessibilityHidden(true)
  }
}
