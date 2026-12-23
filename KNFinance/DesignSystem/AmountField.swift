//
//  AmountField.swift
//  KNFinance
//
//  Поле суммы в сомони: одинаковое в переводах и при разделении счёта.
//

import SwiftUI

struct AmountField: View {
  @Binding var text: String
  /// Что прочитает VoiceOver: само поле подписано только нулём.
  var label = "Сумма в сомони"
  var identifier = "amount"
  var focus: FocusState<Bool>.Binding? = nil

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: 8) {
      if let focus { field.focused(focus) } else { field }
      Text("TJS").font(.subheadline.weight(.semibold)).foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }
    .padding(.horizontal, 16).padding(.vertical, 12)
    .card(Radius.medium)
  }

  private var field: some View {
    TextField("0", text: $text)
      .font(.system(size: 28, weight: .semibold, design: .rounded))
      .keyboardType(.decimalPad)
      .accessibilityLabel(label)
      .accessibilityIdentifier(identifier)
  }
}
