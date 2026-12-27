//
//  Theme.swift
//  KNFinance
//
//  Палитра бренда: чёрный графит, фирменный красный, платина и серебро.
//

import SwiftUI
import UIKit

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
  /// То же для окон UIKit.
  var interfaceStyle: UIUserInterfaceStyle {
    switch self {
    case .system: .unspecified
    case .light: .light
    case .dark: .dark
    }
  }
}

enum Ink {
  private static func dynamic(light: UIColor, dark: UIColor) -> Color {
    Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
  }
  private static func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> UIColor {
    UIColor(red: r / 255, green: g / 255, blue: b / 255, alpha: 1)
  }

  /// Фон: тёплая слоновая кость днём, глубокий графит ночью.
  static let background = dynamic(light: rgb(246, 245, 242), dark: rgb(9, 9, 11))
  /// Поверхность карточек.
  static let surface = dynamic(light: .white, dark: rgb(21, 21, 24))
  /// Приподнятая поверхность: поля ввода, клавиши.
  static let raised = dynamic(light: rgb(238, 236, 232), dark: rgb(31, 31, 35))
  /// Тонкая линия-обводка.
  static let hairline = dynamic(
    light: UIColor(white: 0, alpha: 0.07), dark: UIColor(white: 1, alpha: 0.08))

  /// Второстепенный текст. Темнее системного в светлой теме: контраст не ниже 4,5 на всех поверхностях.
  static let secondary = dynamic(light: rgb(96, 96, 102), dark: rgb(164, 164, 172))

  /// Фирменный красный KN.
  static let red = Color(red: 224 / 255, green: 0, blue: 36 / 255)
  /// Красный для текста и мелких значков: в тёмной теме светлее фирменного, контраст не ниже 4,5.
  static let redText = dynamic(light: rgb(204, 0, 33), dark: rgb(255, 92, 108))
  /// Расходы на графиках и шкалах: спокойный графит, красный остаётся главным действиям и бренду.
  static let spending = dynamic(light: rgb(92, 98, 110), dark: rgb(168, 174, 186))
  /// Ошибки и предупреждения: янтарный, контраст не ниже 4,5.
  static let warning = dynamic(light: rgb(146, 82, 0), dark: rgb(255, 184, 77))
  /// Платина: холодный нейтральный акцент вместо золота.
  static let platinum = dynamic(light: rgb(108, 114, 126), dark: rgb(206, 210, 218))

  /// Витринные карточки (шапки экранов): графит ночью, светлый фарфор днём.
  static let heroTop = dynamic(light: .white, dark: UIColor(white: 0.15, alpha: 1))
  static let heroBottom = dynamic(light: rgb(236, 233, 228), dark: UIColor(white: 0.045, alpha: 1))
  /// Блик витринной карточки: серебряный днём, чтобы карточка не розовела, красный ночью.
  static let heroGlow = dynamic(light: rgb(150, 156, 168), dark: rgb(224, 0, 36))
  /// Свечение экрана блокировки: белое днём, чтобы фон не розовел, красное ночью.
  static let lockGlow = dynamic(light: .white, dark: UIColor(red: 224 / 255, green: 0, blue: 36 / 255, alpha: 0.16))
  /// Текст на витринной карточке.
  static let heroText = dynamic(light: rgb(20, 20, 24), dark: .white)
  /// Контрастный к heroText цвет (символ на плашке).
  static let heroInverse = dynamic(light: .white, dark: .black)
  /// Тонкие линии и водяные знаки на витринной карточке.
  static let heroLine = dynamic(light: UIColor(white: 0, alpha: 0.07), dark: UIColor(white: 1, alpha: 0.06))

  /// Поступления: глубокий изумруд, спокойный и читаемый в обеих темах.
  static let positive = dynamic(light: rgb(14, 168, 104), dark: rgb(52, 222, 146))

  /// Поступления в тексте: в светлой теме темнее, контраст не ниже 4,5.
  static let positiveText = dynamic(light: rgb(8, 122, 74), dark: rgb(52, 222, 146))

  /// Красная заливка кнопок и акцентных плашек.
  static let action = LinearGradient(
    colors: [Color(red: 0.91, green: 0.05, blue: 0.18), red, Color(red: 0.62, green: 0, blue: 0.11)],
    startPoint: .topLeading, endPoint: .bottomTrailing)

  /// Градиент фирменного кольца (красный → платина).
  static let signature = AngularGradient(
    colors: [red, Color(white: 0.86), red], center: .center)
}

/// Отступы экранов.
enum Space {
  /// Поля экрана. Ленты во всю ширину компенсируют их отрицательным отступом.
  static let screen: CGFloat = 20
  /// Запас под нижней панелью и кнопкой QR.
  static let belowBar: CGFloat = 72
}

/// Скругления: чем крупнее элемент, тем больше радиус.
enum Radius {
  /// Плашки, миниатюры, поля.
  static let small: CGFloat = 14
  /// Компактные карточки и строки выбора.
  static let medium: CGFloat = 16
  /// Банковская карта и плитки.
  static let card: CGFloat = 18
  /// Списки и панели.
  static let panel: CGFloat = 22
  /// Витринные карточки.
  static let hero: CGFloat = 28
}

/// Спокойные тона услуг и категорий: приглушённые, тональные (без переходов между разными цветами),
/// в светлой теме темнее, в тёмной светлее, чтобы держать контраст.
enum Tone {
  private static func shade(_ light: (CGFloat, CGFloat, CGFloat), _ dark: (CGFloat, CGFloat, CGFloat),
                            factor: CGFloat) -> Color {
    Color(uiColor: UIColor { traits in
      let c = traits.userInterfaceStyle == .dark ? dark : light
      return UIColor(red: c.0 * factor / 255, green: c.1 * factor / 255, blue: c.2 * factor / 255, alpha: 1)
    })
  }
  private static func pair(_ light: (CGFloat, CGFloat, CGFloat), _ dark: (CGFloat, CGFloat, CGFloat)) -> [Color] {
    [shade(light, dark, factor: 1), shade(light, dark, factor: 0.78)]
  }

  static let red = pair((200, 16, 46), (236, 64, 82))
  static let coral = pair((190, 84, 60), (226, 124, 100))
  static let amber = pair((168, 118, 34), (216, 168, 86))
  static let plum = pair((118, 78, 136), (170, 134, 196))
  static let teal = pair((26, 122, 116), (88, 180, 168))
  static let slate = pair((72, 96, 146), (130, 154, 206))
  static let sea = pair((34, 126, 90), (96, 188, 144))
  static let graphite = pair((92, 96, 106), (168, 172, 182))
}