//
//  PINRecord.swift
//  KNFinance
//
//  Запись PIN-кода для Keychain: соль, число проходов и хеш хранятся вместе.
//

import CommonCrypto
import CryptoKit
import Foundation

nonisolated struct PINRecord: Codable, Equatable {
  /// PBKDF2 замедляет перебор: у PIN из четырёх цифр всего десять тысяч вариантов.
  static let rounds: UInt32 = 200_000

  let salt: Data
  let hash: Data
  /// `nil` у записей прежнего формата: один проход SHA-256.
  let rounds: UInt32?

  init(pin: String) throws {
    var salt = Data(count: 16)
    for index in salt.indices { salt[index] = .random(in: .min ... .max) }
    self.salt = salt
    rounds = Self.rounds
    hash = try Self.derive(pin, salt: salt, rounds: Self.rounds)
  }

  init(legacyHash: Data, salt: Data) {
    hash = legacyHash
    self.salt = salt
    rounds = nil
  }

  func matches(_ pin: String) -> Bool {
    guard let rounds else { return Data(SHA256.hash(data: salt + Data(pin.utf8))) == hash }
    return (try? Self.derive(pin, salt: salt, rounds: rounds)) == hash
  }

  private static func derive(_ pin: String, salt: Data, rounds: UInt32) throws -> Data {
    let password = pin.utf8.map { CChar(bitPattern: $0) }
    let saltBytes = [UInt8](salt)
    let length = 32
    var key = [UInt8](repeating: 0, count: length)
    let status = CCKeyDerivationPBKDF(
      CCPBKDFAlgorithm(kCCPBKDF2), password, password.count, saltBytes, saltBytes.count,
      CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), rounds, &key, length)
    guard status == Int32(kCCSuccess) else { throw SecretStoreError(status: status) }
    return Data(key)
  }
}
