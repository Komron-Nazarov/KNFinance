import Foundation

/// Цель накопления («копилка»).
nonisolated struct SavingsGoal: Identifiable, Hashable, Codable, Sendable {
    let id: UUID
    var title: String
    var emoji: String
    var target: Money
    var saved: Money
    var deadline: Date?

    init(id: UUID = UUID(), title: String, emoji: String, target: Money, saved: Money, deadline: Date? = nil) {
        self.id = id
        self.title = title
        self.emoji = emoji
        self.target = target
        self.saved = saved
        self.deadline = deadline
    }

    /// Прогресс от 0 до 1.
    var progress: Double {
        guard target.amount > 0 else { return 0 }
        return min(max(saved.doubleValue / target.doubleValue, 0), 1)
    }

    var remaining: Money {
        let rest = target.amount - saved.amount
        return Money(rest > 0 ? rest : 0, target.currency)
    }

    var isCompleted: Bool { saved.amount >= target.amount }
}
