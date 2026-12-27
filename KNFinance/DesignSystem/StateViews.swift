//
//  StateViews.swift
//  KNFinance
//
//  Общие состояния данных: загрузка, пусто, ошибка.
//

import SwiftUI

/// Место списка, когда показать нечего: идёт загрузка, данных нет или нет связи.
struct ListStateView: View {
  enum Kind: Equatable {
    case loading
    case empty(symbol: String, text: String)
    case failed(String)
  }

  let kind: Kind
  var retry: (() async -> Void)? = nil

  var body: some View {
    VStack(spacing: 10) {
      switch kind {
      case .loading:
        ProgressView()
        Text("Загружаем операции…")
      case .empty(let symbol, let text):
        icon(symbol)
        Text(text)
      case .failed(let text):
        icon("wifi.exclamationmark")
        Text(text)
        if let retry { RetryButton(action: retry) }
      }
    }
    .font(.subheadline).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
    .frame(maxWidth: .infinity).padding(.vertical, 28).padding(.horizontal, 16)
  }

  private func icon(_ symbol: String) -> some View {
    Image(systemName: symbol).font(.title2.weight(.light)).accessibilityHidden(true)
  }
}

/// Плашка о проблеме над содержимым экрана.
struct ProblemBanner: View {
  let text: String
  var symbol = "exclamationmark.triangle"
  var retry: (() async -> Void)? = nil

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: symbol).font(.body.weight(.semibold)).accessibilityHidden(true)
      Text(text).font(.subheadline).frame(maxWidth: .infinity, alignment: .leading)
      if let retry { RetryButton(action: retry) }
    }
    .padding(14).card(Radius.card)
  }
}

/// «Повторить»: не даёт нажать второй раз, пока идёт попытка.
struct RetryButton: View {
  let action: () async -> Void
  @State private var running = false

  var body: some View {
    Button("Повторить") {
      running = true
      Task {
        await action()
        running = false
      }
    }
    .font(.subheadline.weight(.semibold)).foregroundStyle(Ink.redText)
    .frame(minHeight: 44).contentShape(Rectangle())
    .buttonStyle(PressScaleStyle())
    .disabled(running)
    .accessibilityIdentifier("state.retry")
  }
}

extension Bank {
  /// Что показать вместо пустого списка операций.
  func historyState(empty text: String, symbol: String) -> ListStateView.Kind {
    guard awaitsHistory else { return .empty(symbol: symbol, text: text) }
    return problem.map(ListStateView.Kind.failed) ?? .loading
  }
}
