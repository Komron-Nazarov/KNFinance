//
//  PhoneNumber.swift
//  KNFinance
//
//  Номер телефона для переводов: девять цифр считаются таджикским номером.
//

import Foundation

struct PhoneNumber: Equatable {
  /// Только цифры, с кодом страны.
  let digits: String

  init?(_ input: String) {
    var digits = input.filter(\.isNumber)
    if digits.count == 9 { digits = "992" + digits }
    guard (10...15).contains(digits.count) else { return nil }
    self.digits = digits
  }

  /// «+992 90 123 45 67» для Таджикистана, иначе «+» и цифры группами.
  var display: String {
    let chars = Array(digits)
    func part(_ range: Range<Int>) -> String { String(chars[range]) }
    if digits.hasPrefix("992"), chars.count == 12 {
      return "+992 \(part(3..<5)) \(part(5..<8)) \(part(8..<10)) \(part(10..<12))"
    }
    if digits.hasPrefix("1"), chars.count == 11 {
      return "+1 (\(part(1..<4))) \(part(4..<7))-\(part(7..<11))"
    }
    return "+" + digits
  }
}
