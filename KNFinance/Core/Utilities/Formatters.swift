import Foundation

nonisolated extension Money {
    /// Форматирует сумму в стиле банковских приложений: `1 234,56 смн`, `−50,00 $`.
    /// - Parameters:
    ///   - showSign: показывать «+» для положительных сумм.
    ///   - hideFraction: скрыть копейки (для крупных итогов).
    func formatted(showSign: Bool = false, hideFraction: Bool = false) -> String {
        let style = Decimal.FormatStyle.number
            .precision(.fractionLength(hideFraction ? 0 : currency.fractionDigits))
            .grouping(.automatic)
            .locale(Locale(identifier: "ru_RU"))
        let number = magnitude.amount.formatted(style)
        let sign: String
        if amount < 0 {
            sign = "−"
        } else if showSign && amount > 0 {
            sign = "+"
        } else {
            sign = ""
        }
        return "\(sign)\(number) \(currency.symbol)"
    }

    /// Строка-заглушка для режима скрытого баланса.
    static let hiddenPlaceholder = "•••••"
}

nonisolated enum CardNumberFormatter {
    /// Оставляет только цифры.
    static func digits(_ value: String) -> String {
        value.filter(\.isWholeNumber)
    }

    /// `4400123412341234` → `4400 1234 1234 1234`.
    static func format(_ value: String) -> String {
        let onlyDigits = Self.digits(value).prefix(19)
        var result = ""
        for (index, character) in onlyDigits.enumerated() {
            if index > 0 && index % 4 == 0 { result.append(" ") }
            result.append(character)
        }
        return result
    }

    /// `4400123412341234` → `•••• 1234`.
    static func masked(_ value: String) -> String {
        "•••• " + String(Self.digits(value).suffix(4))
    }
}

nonisolated enum PhoneFormatter {
    static let countryCode = "992"

    /// Приводит номер к виду из 12 цифр с кодом страны (`992XXXXXXXXX`), если это возможно.
    static func normalize(_ value: String) -> String {
        let digits = value.filter(\.isWholeNumber)
        if digits.count == 9 { return countryCode + digits }
        return digits
    }

    /// `992931234567` → `+992 93 123 45 67`.
    static func format(_ value: String) -> String {
        let digits = Array(normalize(value))
        guard digits.count == 12 else { return value }
        let parts = [
            String(digits[0..<3]),
            String(digits[3..<5]),
            String(digits[5..<8]),
            String(digits[8..<10]),
            String(digits[10..<12]),
        ]
        return "+" + parts.joined(separator: " ")
    }

    /// Форматирование «на лету» при вводе локального номера: `93 123 45 67`.
    static func formatLocalInput(_ value: String) -> String {
        var digits = value.filter(\.isWholeNumber)
        if digits.hasPrefix(countryCode) && digits.count > 9 {
            digits.removeFirst(countryCode.count)
        }
        let limited = Array(digits.prefix(9))
        var result = ""
        for (index, character) in limited.enumerated() {
            if [2, 5, 7].contains(index) { result.append(" ") }
            result.append(character)
        }
        return result
    }
}

nonisolated enum AmountParser {
    /// Разбирает введённую пользователем сумму: допускает пробелы, запятую и точку.
    static func parse(_ text: String) -> Decimal? {
        let cleaned = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: "\u{202F}", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard !cleaned.isEmpty,
              cleaned.allSatisfy({ $0.isWholeNumber || $0 == "." }),
              cleaned.filter({ $0 == "." }).count <= 1
        else { return nil }
        if let dot = cleaned.firstIndex(of: "."), cleaned[cleaned.index(after: dot)...].count > 2 {
            return nil
        }
        return Decimal(string: cleaned, locale: Locale(identifier: "en_US_POSIX"))
    }

    /// Ограничивает ввод в поле суммы: только цифры и один разделитель, максимум 2 знака после него.
    static func sanitizeInput(_ text: String) -> String {
        var result = ""
        var hasSeparator = false
        var fractionCount = 0
        for character in text {
            if character.isWholeNumber {
                if hasSeparator {
                    guard fractionCount < 2 else { continue }
                    fractionCount += 1
                }
                result.append(character)
            } else if (character == "," || character == ".") && !hasSeparator {
                hasSeparator = true
                result.append(result.isEmpty ? "0," : ",")
            }
        }
        return result
    }
}
