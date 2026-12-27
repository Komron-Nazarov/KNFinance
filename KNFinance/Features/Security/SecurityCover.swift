//
//  SecurityCover.swift
//  KNFinance
//
//  Экран блокировки и заслонка в отдельном окне: они закрывают и открытые листы,
//  и системные окна приложения, чего обычный overlay не умеет.
//

import SwiftUI
import UIKit

@MainActor @Observable final class SecurityCover {
  enum Kind: Equatable {
    case none, lock, shield
    /// Подтверждение действия PIN-кодом.
    case confirm(UUID)
  }

  /// Приложение вернулось из фона и активно. Системное окно Face ID делает сцену неактивной,
  /// но не фоновой, поэтому запрос биометрии не повторяется после отмены.
  var isForeground = true

  @ObservationIgnored private var window: UIWindow?
  @ObservationIgnored private var shown = Kind.none
  /// Окно приложения: ему возвращается ввод с клавиатуры, когда экран PIN закрыт.
  @ObservationIgnored private weak var host: UIWindow?

  func show(_ kind: Kind, style: UIUserInterfaceStyle, @ViewBuilder content: () -> some View) {
    guard kind != shown else { return }
    if kind == .none {
      hide()
    } else {
      present(UIHostingController(rootView: content()), kind: kind, style: style)
    }
  }

  private func present(_ controller: UIViewController, kind: Kind, style: UIUserInterfaceStyle) {
    guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first
    else { return }
    // Клавиатура живёт в своём окне и осталась бы поверх экрана блокировки.
    if kind != .shield {
      UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
    let previous = window
    let next = UIWindow(windowScene: scene)
    next.windowLevel = .alert + 1
    next.overrideUserInterfaceStyle = style
    controller.view.backgroundColor = .clear
    next.accessibilityViewIsModal = true
    next.rootViewController = controller
    next.isHidden = false
    // Цифры PIN можно набирать и на внешней клавиатуре.
    if kind != .shield {
      if host == nil { host = scene.keyWindow }
      next.makeKey()
    }
    window = next
    shown = kind
    previous?.isHidden = true
  }

  private func hide() {
    shown = .none
    guard let closing = window else { return }
    window = nil
    host?.makeKey()
    host = nil
    closing.isUserInteractionEnabled = false
    UIView.animate(withDuration: 0.25) {
      closing.alpha = 0
    } completion: { _ in
      closing.isHidden = true
    }
  }
}

/// Экран блокировки внутри отдельного окна: окружение главного окна сюда не передаётся.
struct LockScreenHost: View {
  let cover: SecurityCover
  let lock: AppLock
  let name: String
  let onReset: () -> Void

  var body: some View {
    LockScreen(lock: lock, name: name, ready: cover.isForeground, onReset: onReset)
      .tint(.primary)
      .environment(\.locale, Locale(identifier: "ru_RU"))
  }
}
