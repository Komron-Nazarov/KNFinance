//
//  DockVisibility.swift
//  KNFinance
//
//  Нижняя панель видна только на главных экранах разделов.
//  На вложенных страницах она уходит вместе с началом перехода и возвращается при шаге назад.
//

import SwiftUI

@MainActor @Observable final class DockVisibility {
  /// Поверх главного экрана раздела открыта вложенная страница.
  var pushed = false
}

extension View {
  /// Вложенная страница: прячет нижнюю панель.
  func pushedScreen() -> some View { modifier(PushedScreen()) }

  /// Главный экран раздела: возвращает нижнюю панель.
  /// `isCurrent` отличает переход вглубь раздела от переключения на другой раздел.
  func dockRoot(isCurrent: @escaping () -> Bool) -> some View {
    modifier(DockRoot(isCurrent: isCurrent))
  }
}

private struct PushedScreen: ViewModifier {
  /// В листах панели нет, поэтому значения может не быть.
  @Environment(DockVisibility.self) private var dock: DockVisibility?

  func body(content: Content) -> some View {
    content.onAppear { dock?.pushed = true }
  }
}

private struct DockRoot: ViewModifier {
  let isCurrent: () -> Bool
  @Environment(DockVisibility.self) private var dock: DockVisibility?

  func body(content: Content) -> some View {
    content
      .onAppear { dock?.pushed = false }
      // Отменённый жест «назад»: главный экран показался и снова скрылся.
      .onDisappear { if isCurrent() { dock?.pushed = true } }
  }
}
