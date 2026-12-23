//
//  LedgerEntry.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import Foundation

struct LedgerEntry: Codable, Identifiable {
    var id = UUID()
    var date = Date()
    var note: String
    var dirams: Int64

    static func parseAmount(_ input: String) -> Int64? {
        // Вставленная сумма бывает с пробелами между разрядами: «1 000,50».
        let value = input.filter { !$0.isWhitespace }
            .replacingOccurrences(of: ",", with: ".")
        guard value.range(of: #"^[0-9]{1,12}(\.[0-9]{1,2})?$"#, options: .regularExpression) != nil else { return nil }
        let parts = value.components(separatedBy: ".")
        guard let whole = Int64(parts[0]) else { return nil }
        let fraction = parts.count == 2 ? String((parts[1] + "0").prefix(2)) : "00"
        let amount = whole * 100 + (Int64(fraction) ?? 0)
        return amount > 0 ? amount : nil
    }

    static func display(_ amount: Decimal) -> String {
        moneyText(amount)
    }
}
