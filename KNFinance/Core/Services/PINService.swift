import CryptoKit
import Foundation

/// Хранит PIN-код в виде солёного хеша SHA-256 в Keychain и считает неудачные попытки.
final class PINService {
    enum VerificationResult: Equatable {
        case success
        case failure(attemptsLeft: Int)
        case lockedOut
    }

    static let maxAttempts = 5

    private enum Keys {
        static let hash = "pin.hash"
        static let salt = "pin.salt"
        static let attempts = "pin.failedAttempts"
    }

    private let storage: SecureStorage

    init(storage: SecureStorage) {
        self.storage = storage
    }

    var isPINSet: Bool { storage.data(for: Keys.hash) != nil }

    private(set) var failedAttempts: Int {
        get {
            guard let data = storage.data(for: Keys.attempts), let value = Int(String(decoding: data, as: UTF8.self)) else { return 0 }
            return value
        }
        set {
            storage.set(Data(String(newValue).utf8), for: Keys.attempts)
        }
    }

    var attemptsLeft: Int { max(0, Self.maxAttempts - failedAttempts) }

    func setPIN(_ pin: String) {
        let salt = Self.randomSalt()
        storage.set(salt, for: Keys.salt)
        storage.set(Self.hash(pin: pin, salt: salt), for: Keys.hash)
        failedAttempts = 0
    }

    func verify(_ pin: String) -> VerificationResult {
        guard attemptsLeft > 0 else { return .lockedOut }
        guard let salt = storage.data(for: Keys.salt), let stored = storage.data(for: Keys.hash) else {
            return .lockedOut
        }
        if Self.hash(pin: pin, salt: salt) == stored {
            failedAttempts = 0
            return .success
        }
        failedAttempts += 1
        return attemptsLeft == 0 ? .lockedOut : .failure(attemptsLeft: attemptsLeft)
    }

    func reset() {
        storage.remove(Keys.hash)
        storage.remove(Keys.salt)
        storage.remove(Keys.attempts)
    }

    private static func randomSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: 16)
        for index in bytes.indices {
            bytes[index] = UInt8.random(in: .min ... .max)
        }
        return Data(bytes)
    }

    private static func hash(pin: String, salt: Data) -> Data {
        var data = salt
        data.append(Data(pin.utf8))
        return Data(SHA256.hash(data: data))
    }
}
