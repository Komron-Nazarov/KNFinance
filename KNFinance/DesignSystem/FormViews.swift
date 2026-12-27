//
//  FormViews.swift
//  KNFinance
//
//  Элементы форм и настроек: текстовое поле, переключатель, витринная карточка и кнопка внизу экрана.
//

import SwiftUI

/// Текстовое поле в карточке, парное к AmountField.
struct TextInputCard: View {
  let placeholder: String
  @Binding var text: String

  var body: some View {
    TextField(placeholder, text: $text)
      .font(.body.weight(.medium))
      .padding(.horizontal, 16).frame(minHeight: 54)
      .card(Radius.medium)
  }
}

/// Строка настройки с переключателем.
struct ToggleRow: View {
  let title: String
  var detail: String? = nil
  let symbol: String
  @Binding var isOn: Bool

  var body: some View {
    Toggle(isOn: $isOn) {
      HStack(spacing: 14) {
        MarkBadge(symbol: symbol, size: 36)
        VStack(alignment: .leading, spacing: 1) {
          Text(title).font(.subheadline.weight(.semibold))
          if let detail { Text(detail).font(.caption).foregroundStyle(Ink.secondary) }
        }
      }
    }
    .tint(Ink.positive)
    .padding(.horizontal, 14).padding(.vertical, 10)
  }
}

/// Черта между строками карточки, выровненная по тексту.
struct RowDivider: View {
  var body: some View { Divider().overlay(Ink.hairline).padding(.leading, 64) }
}

extension View {
  /// Витринная карточка: шапка экрана с главной суммой.
  func heroCard() -> some View {
    self.foregroundStyle(Ink.heroText)
      .padding(20)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background(LinearGradient(colors: [Ink.heroTop, Ink.heroBottom],
                                 startPoint: .topLeading, endPoint: .bottomTrailing),
                  in: .rect(cornerRadius: Radius.hero, style: .continuous))
      .overlay(RoundedRectangle(cornerRadius: Radius.hero, style: .continuous)
        .strokeBorder(Ink.hairline, lineWidth: 0.75))
  }

  /// Главная кнопка, закреплённая внизу формы: остаётся видна над клавиатурой.
  func bottomAction(_ title: String, disabled: Bool = false,
                    action: @escaping () -> Void) -> some View {
    safeAreaInset(edge: .bottom, spacing: 0) {
      Button(action: action) { Text(title).primaryAction() }
        .buttonStyle(PressScaleStyle())
        .keyboardShortcut(.defaultAction)
        .disabled(disabled)
        .padding(.horizontal, Space.screen).padding(.vertical, 12)
        .background(Ink.background)
    }
  }
}
