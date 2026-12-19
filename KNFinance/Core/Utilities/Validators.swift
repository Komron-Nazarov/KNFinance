import Foundation

nonisolated enum Validators {
    /// Проверка номера карты по алгоритму Луна.
    static func isValidCardNumber(_ value: String) -> Bool {
        let digits = value.filter(\.isWholeNumber).compactMap(\.wholeNumberValue)
        guard (13...19).contains(digits.count) else { return false }
        var sum = 0
        for (index, digit) in digits.reversed().enumerated() {
            if index % 2 == 1 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        return sum % 10 == 0
    }

    /// Таджикский мобильный номер: 9 цифр или 12 с кодом 992.
    static func isValidPhone(_ value: String) -> Bool {
        let normalized = PhoneFormatter.normalize(value)
        return normalized.count == 12 && normalized.hasPrefix(PhoneFormatter.countryCode)
    }

    static func isValidEmail(_ value: String) -> Bool {
        let pattern = #/[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}/#
        return value.wholeMatch(of: pattern) != nil
    }

    /// PIN-код: ровно 4 цифры и не «простой» (1111, 1234, 4321…).
    static func isStrongPIN(_ pin: String) -> Bool {
        let digits = pin.compactMap(\.wholeNumberValue)
        guard digits.count == 4, pin.count == 4 else { return false }
        if Set(digits).count == 1 { return false }
        let ascending = zip(digits, digits.dropFirst()).allSatisfy { $1 - $0 == 1 }
        let descending = zip(digits, digits.dropFirst()).allSatisfy { $0 - $1 == 1 }
        return !(ascending || descending)
    }
}
