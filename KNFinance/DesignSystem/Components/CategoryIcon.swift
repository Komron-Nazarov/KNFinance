import Foundation
import SwiftUI
import UIKit

/// Круглая иконка категории или произвольного символа.
struct CategoryIcon: View {
    let systemImage: String
    let color: Color
    var size: CGFloat = 44

    init(systemImage: String, color: Color, size: CGFloat = 44) {
        self.systemImage = systemImage
        self.color = color
        self.size = size
    }

    init(category: TransactionCategory, size: CGFloat = 44) {
        self.init(systemImage: category.systemImage, color: category.color, size: size)
    }

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(color.opacity(0.15), in: .circle)
            .accessibilityHidden(true)
    }
}

/// Аватар с инициалами.
struct InitialsAvatar: View {
    let initials: String
    var size: CGFloat = 44
    var color: Color = Theme.brand

    var body: some View {
        Text(initials)
            .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(
                LinearGradient(colors: [color, color.opacity(0.65)], startPoint: .topLeading, endPoint: .bottomTrailing),
                in: .circle
            )
            .accessibilityHidden(true)
    }
}
