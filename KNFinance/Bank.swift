import Foundation
import SwiftUI

enum Profile: String, CaseIterable, Codable {
    case komron, somon
    var name: String { self == .komron ? "Комрон" : "Сомон" }
    var other: Profile { self == .komron ? .somon : .komron }
    var digits: String { self == .komron ? "4802" : "5127" }
}

func money(_ value: Int64) -> String {
    (Decimal(value) / 100).formatted(.number.locale(Locale(identifier: "ru_RU")).precision(.fractionLength(2))) + " с."
}

struct Operation: Identifiable, Codable, Equatable {
    let id, sender, recipient: String
    let amount: Int64
    let title, date: String
    var time: Date { ISO8601DateFormatter().date(from: date) ?? .distantPast }
    func signed(_ p: Profile) -> Int64 { recipient == p.rawValue ? amount : -amount }
    func counterparty(_ p: Profile) -> String {
        let other = sender == p.rawValue ? recipient : sender
        return Profile(rawValue: other)?.name ?? title
    }
}

@MainActor @Observable final class Bank {
    let defaults: UserDefaults
    var profile: Profile { didSet { defaults.set(profile.rawValue, forKey: "bank.profile") } }
    private(set) var entries: [Operation] = []
    var problem: String?
    private(set) var blocked: [String: Bool]
    var cardLocked: Bool { blocked[profile.rawValue] == true }
    var history: [Operation] {
        entries.filter { $0.sender == profile.rawValue || $0.recipient == profile.rawValue }.sorted { $0.date > $1.date }
    }
    var balance: Int64 { history.reduce(0) { $0 + $1.signed(profile) } }
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        profile = Profile(rawValue: defaults.string(forKey: "bank.profile") ?? "") ?? .komron
        blocked = defaults.dictionary(forKey: "bank.cards") as? [String: Bool] ?? [:]
        do {
            let data = try defaults.data(forKey: "bank.local.v1") ?? Data(contentsOf: Bundle.main.url(forResource: "seed", withExtension: "json")!)
            entries = try JSONDecoder().decode([Operation].self, from: data)
        } catch { problem = "Не удалось прочитать историю." }
    }
    func sendLocal(amount: Int64, recipient: Profile, key: String) throws -> Operation {
        if let existing = entries.first(where: { $0.id == key }) {
            guard existing.sender == profile.rawValue, existing.recipient == recipient.rawValue,
                  existing.amount == amount else { throw BankError("Параметры операции изменились.") }
            return existing
        }
        guard problem == nil, amount > 0, amount <= balance, recipient != profile else {
            throw BankError("Проверьте сумму и доступный остаток.")
        }
        let op = Operation(id: key, sender: profile.rawValue, recipient: recipient.rawValue,
                           amount: amount, title: "Перевод", date: ISO8601DateFormatter().string(from: Date()))
        let updated = [op] + entries
        defaults.set(try JSONEncoder().encode(updated), forKey: "bank.local.v1")
        entries = updated
        return op
    }
    func toggleCard() {
        blocked[profile.rawValue] = !cardLocked
        defaults.set(blocked, forKey: "bank.cards")
    }
}

struct BankError: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}
