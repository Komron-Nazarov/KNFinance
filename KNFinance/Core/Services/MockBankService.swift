import Foundation

/// Демо-реализация API банка: данные генерируются локально, сеть имитируется задержкой.
final class MockBankService: BankServicing {
    /// Код подтверждения в демо-режиме.
    static let demoOTP = "123456"

    private let latency: Duration
    private let seed: UInt64
    var shouldFailNextRequest = false

    init(latency: Duration = .milliseconds(600), seed: UInt64 = 42) {
        self.latency = latency
        self.seed = seed
    }

    private func simulateNetwork() async throws {
        if latency > .zero {
            try await Task.sleep(for: latency)
        }
        if shouldFailNextRequest {
            shouldFailNextRequest = false
            throw BankError.network
        }
    }

    func requestOTP(phone: String) async throws {
        try await simulateNetwork()
        guard Validators.isValidPhone(phone) else { throw BankError.invalidPhone }
    }

    func verifyOTP(phone: String, code: String) async throws -> UserProfile {
        try await simulateNetwork()
        guard code == Self.demoOTP else { throw BankError.invalidOTP }
        var profile = MockData.profile
        profile.phone = PhoneFormatter.normalize(phone)
        return profile
    }

    func loadSnapshot() async throws -> BankSnapshot {
        try await simulateNetwork()
        return MockData.snapshot(seed: seed)
    }

    func submitTransfer(_ request: TransferRequest) async throws -> String {
        try await simulateNetwork()
        return Transaction.makeReference()
    }

    func submitPayment(_ request: PaymentRequest) async throws -> String {
        try await simulateNetwork()
        return Transaction.makeReference()
    }

    func updateCard(_ card: Card) async throws -> Card {
        try await simulateNetwork()
        return card
    }
}
