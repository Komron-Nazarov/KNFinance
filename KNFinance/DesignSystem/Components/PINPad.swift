import Foundation
import SwiftUI
import UIKit

/// Индикатор введённых цифр PIN-кода.
struct PINDots: View {
    let count: Int
    var length = 4
    var isError = false

    var body: some View {
        HStack(spacing: Theme.Spacing.l) {
            ForEach(0..<length, id: \.self) { index in
                Circle()
                    .fill(index < count ? (isError ? Theme.danger : Theme.brand) : Color.secondary.opacity(0.25))
                    .frame(width: 14, height: 14)
                    .scaleEffect(index < count ? 1.15 : 1)
                    .animation(.bouncy(duration: 0.25), value: count)
            }
        }
        .phaseAnimator([0, 1, 0], trigger: isError) { content, phase in
            content.offset(x: isError ? CGFloat(phase) * 10 : 0)
        }
        .accessibilityElement()
        .accessibilityLabel("Введено цифр: \(count) из \(length)")
    }
}

/// Цифровая клавиатура для ввода PIN-кода.
struct PINPad: View {
    enum Key: Hashable {
        case digit(Int)
        case biometrics
        case delete
        case empty
    }

    var biometricsImage: String?
    let onKey: (Key) -> Void

    private var rows: [[Key]] {
        [
            [.digit(1), .digit(2), .digit(3)],
            [.digit(4), .digit(5), .digit(6)],
            [.digit(7), .digit(8), .digit(9)],
            [biometricsImage == nil ? .empty : .biometrics, .digit(0), .delete],
        ]
    }

    var body: some View {
        VStack(spacing: Theme.Spacing.m) {
            ForEach(rows, id: \.self) { row in
                HStack(spacing: Theme.Spacing.xl) {
                    ForEach(row, id: \.self) { key in
                        keyView(key)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func keyView(_ key: Key) -> some View {
        switch key {
        case .digit(let value):
            Button {
                onKey(key)
            } label: {
                Text("\(value)")
                    .font(.system(size: 30, weight: .medium, design: .rounded))
                    .frame(width: 76, height: 76)
                    .glassEffect(.regular.interactive(), in: .circle)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(value)")
        case .biometrics:
            Button {
                onKey(key)
            } label: {
                Image(systemName: biometricsImage ?? "faceid")
                    .font(.system(size: 28))
                    .frame(width: 76, height: 76)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.brand)
            .accessibilityLabel("Войти по биометрии")
        case .delete:
            Button {
                onKey(key)
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 24))
                    .frame(width: 76, height: 76)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Удалить")
        case .empty:
            Color.clear.frame(width: 76, height: 76)
        }
    }
}
