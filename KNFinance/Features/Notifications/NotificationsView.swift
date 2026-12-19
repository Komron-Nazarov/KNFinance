import Foundation
import SwiftUI
import UIKit

/// Лента уведомлений.
struct NotificationsView: View {
    @Environment(BankStore.self) private var store

    var body: some View {
        List {
            ForEach(store.notifications) { notification in
                HStack(alignment: .top, spacing: Theme.Spacing.s) {
                    CategoryIcon(systemImage: notification.kind.systemImage, color: color(for: notification.kind), size: 40)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(notification.title)
                                .font(.subheadline.weight(notification.isRead ? .regular : .semibold))
                            Spacer()
                            if !notification.isRead {
                                Circle().fill(Theme.brand).frame(width: 8, height: 8)
                            }
                        }
                        Text(notification.body)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(notification.date.formatted(.relative(presentation: .named)))
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(.vertical, 4)
                .contentShape(.rect)
                .onTapGesture { store.markRead(notification.id) }
            }
        }
        .overlay {
            if store.notifications.isEmpty {
                ContentUnavailableView("Уведомлений нет", systemImage: "bell.slash")
            }
        }
        .navigationTitle("Уведомления")
        .toolbar {
            if store.unreadNotificationsCount > 0 {
                Button("Прочитать все") {
                    withAnimation { store.markAllNotificationsRead() }
                }
            }
        }
    }

    private func color(for kind: BankNotification.Kind) -> Color {
        switch kind {
        case .transaction: Theme.brand
        case .security: .orange
        case .promo: .pink
        case .system: .teal
        }
    }
}
