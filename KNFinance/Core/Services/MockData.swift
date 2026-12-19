import Foundation

/// Демо-данные клиента банка.
nonisolated enum MockData {
    // Фиксированные идентификаторы, чтобы данные были стабильны между запусками.
    static let mainAccountID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000001")!
    static let usdAccountID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000002")!
    static let savingsAccountID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000003")!
    static let depositAccountID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000004")!
    static let creditAccountID = UUID(uuidString: "6F1C2A10-0000-4000-8000-000000000005")!

    static let mainCardID = UUID(uuidString: "C4A2D000-0000-4000-8000-000000000001")!
    static let usdCardID = UUID(uuidString: "C4A2D000-0000-4000-8000-000000000002")!
    static let creditCardID = UUID(uuidString: "C4A2D000-0000-4000-8000-000000000003")!

    static let profile = UserProfile(
        firstName: "Комрон",
        lastName: "Назаров",
        phone: "992931234567",
        email: "client@knfinance.tj",
        tier: .premium,
        customerSince: Calendar.current.date(byAdding: .year, value: -3, to: .now) ?? .now
    )

    static func snapshot(seed: UInt64 = 42, now: Date = .now) -> BankSnapshot {
        var generator = SeededGenerator(seed: seed)
        let accounts = makeAccounts(now: now)
        let cards = makeCards()
        return BankSnapshot(
            profile: profile,
            accounts: accounts,
            cards: cards,
            transactions: makeTransactions(using: &generator, now: now),
            contacts: contacts,
            providers: providers,
            templates: templates,
            goals: makeGoals(now: now),
            rates: makeRates(using: &generator),
            notifications: makeNotifications(now: now)
        )
    }

    // MARK: - Счета

    static func makeAccounts(now: Date) -> [Account] {
        let calendar = Calendar.current
        return [
            Account(
                id: mainAccountID,
                name: "Основной",
                kind: .current,
                balance: Money(Decimal(string: "24850.75")!, .tjs),
                number: "20216972100000012345",
                isPrimary: true,
                openedAt: calendar.date(byAdding: .year, value: -3, to: now) ?? now
            ),
            Account(
                id: usdAccountID,
                name: "Долларовый",
                kind: .current,
                balance: Money(Decimal(string: "1320.40")!, .usd),
                number: "20216840100000067890",
                openedAt: calendar.date(byAdding: .year, value: -2, to: now) ?? now
            ),
            Account(
                id: savingsAccountID,
                name: "Копилка",
                kind: .savings,
                balance: Money(Decimal(string: "15400.00")!, .tjs),
                number: "20218972100000054321",
                interestRate: 12,
                openedAt: calendar.date(byAdding: .month, value: -10, to: now) ?? now
            ),
            Account(
                id: depositAccountID,
                name: "Депозит «Надёжный»",
                kind: .deposit,
                balance: Money(Decimal(string: "50000.00")!, .tjs),
                number: "20219972100000098765",
                interestRate: Decimal(string: "14.5"),
                openedAt: calendar.date(byAdding: .month, value: -4, to: now) ?? now
            ),
            Account(
                id: creditAccountID,
                name: "Кредитная карта",
                kind: .credit,
                balance: Money(Decimal(string: "-3200.00")!, .tjs),
                number: "20217972100000011223",
                interestRate: 24,
                creditLimit: Money(20_000, .tjs),
                openedAt: calendar.date(byAdding: .year, value: -1, to: now) ?? now
            ),
        ]
    }

    static func makeCards() -> [Card] {
        [
            Card(
                id: mainCardID,
                accountID: mainAccountID,
                title: "KN Black",
                holderName: "KOMRON NAZAROV",
                number: luhnNumber(prefix: "4400430", length: 16, tail: "4821"),
                expiryMonth: 9,
                expiryYear: 2030,
                network: .visa,
                kind: .debit,
                design: .midnight,
                isAbroadPaymentsEnabled: true,
                cashbackPercent: 2
            ),
            Card(
                id: usdCardID,
                accountID: usdAccountID,
                title: "KN Travel",
                holderName: "KOMRON NAZAROV",
                number: luhnNumber(prefix: "5375410", length: 16, tail: "1907"),
                expiryMonth: 3,
                expiryYear: 2029,
                network: .mastercard,
                kind: .debit,
                design: .ocean,
                isAbroadPaymentsEnabled: true,
                cashbackPercent: 1
            ),
            Card(
                id: creditCardID,
                accountID: creditAccountID,
                title: "KN Credit",
                holderName: "KOMRON NAZAROV",
                number: luhnNumber(prefix: "9762000", length: 16, tail: "5560"),
                expiryMonth: 12,
                expiryYear: 2028,
                network: .kortiMilli,
                kind: .credit,
                design: .sunset,
                limits: Card.Limits(dailyPurchase: 20_000, dailyWithdrawal: 5_000, monthlyOnline: 20_000),
                cashbackPercent: Decimal(string: "1.5")!
            ),
        ]
    }

    /// Генерирует номер карты, проходящий проверку Луна, с заданным префиксом и окончанием (окончание может сдвинуться на контрольную цифру).
    static func luhnNumber(prefix: String, length: Int, tail: String) -> String {
        let zeros = String(repeating: "0", count: max(0, length - 1 - prefix.count - (tail.count - 1)))
        let body = prefix + zeros + String(tail.dropLast())
        let digits = body.compactMap(\.wholeNumberValue)
        var sum = 0
        for (index, digit) in digits.reversed().enumerated() {
            if index % 2 == 0 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        let check = (10 - sum % 10) % 10
        return body + String(check)
    }

    // MARK: - Операции

    private struct Merchant {
        let name: String
        let category: TransactionCategory
        let range: ClosedRange<Int>
    }

    private static let merchants: [Merchant] = [
        Merchant(name: "Супермаркет «Сабзавот»", category: .groceries, range: 40...420),
        Merchant(name: "Маркет 24", category: .groceries, range: 15...160),
        Merchant(name: "Кофейня «Бодом»", category: .restaurants, range: 25...90),
        Merchant(name: "Чайхана «Рохат»", category: .restaurants, range: 60...350),
        Merchant(name: "Такси «Сафар»", category: .transport, range: 12...65),
        Merchant(name: "АЗС «Нафт»", category: .transport, range: 150...600),
        Merchant(name: "Магазин «Сафо»", category: .shopping, range: 120...1500),
        Merchant(name: "Электроника «Технопарк»", category: .shopping, range: 300...4500),
        Merchant(name: "Аптека «Шифо»", category: .health, range: 20...380),
        Merchant(name: "Кинотеатр «Ватан»", category: .entertainment, range: 40...160),
        Merchant(name: "Онлайн-подписка Music+", category: .entertainment, range: 39...39),
        Merchant(name: "Книжный «Маърифат»", category: .education, range: 50...400),
    ]

    static func makeTransactions(using generator: inout SeededGenerator, now: Date) -> [Transaction] {
        let calendar = Calendar.current
        var result: [Transaction] = []
        let startOfToday = calendar.startOfDay(for: now)

        for dayOffset in 0..<120 {
            guard let day = calendar.date(byAdding: .day, value: -dayOffset, to: startOfToday) else { continue }
            let dayOfMonth = calendar.component(.day, from: day)

            // Зарплата 5-го числа.
            if dayOfMonth == 5 {
                result.append(Transaction(
                    accountID: mainAccountID,
                    title: "Зарплата",
                    subtitle: "ООО «Сомон Технолоджис»",
                    amount: Money(14_500, .tjs),
                    date: day.addingTimeInterval(10 * 3600),
                    category: .salary,
                    kind: .income
                ))
            }
            // Коммунальные платежи 10-го.
            if dayOfMonth == 10 {
                result.append(Transaction(
                    accountID: mainAccountID,
                    title: "Электроэнергия",
                    subtitle: "Барки Точик • л/с 1029384",
                    amount: Money(-Decimal(Int.random(in: 180...420, using: &generator)), .tjs),
                    date: day.addingTimeInterval(12 * 3600),
                    category: .utilities,
                    kind: .payment
                ))
                result.append(Transaction(
                    accountID: mainAccountID,
                    title: "Мобильная связь",
                    subtitle: "+992 93 123 45 67",
                    amount: Money(-100, .tjs),
                    date: day.addingTimeInterval(12.5 * 3600),
                    category: .mobile,
                    kind: .payment
                ))
            }
            // Кешбэк 1-го числа.
            if dayOfMonth == 1 {
                result.append(Transaction(
                    accountID: mainAccountID,
                    title: "Кешбэк за месяц",
                    subtitle: "Программа лояльности KN",
                    amount: Money(Decimal(Int.random(in: 80...260, using: &generator)), .tjs),
                    date: day.addingTimeInterval(9 * 3600),
                    category: .cashback,
                    kind: .income
                ))
            }

            let purchases = Int.random(in: 0...3, using: &generator)
            for index in 0..<purchases {
                let merchant = merchants[Int.random(in: 0..<merchants.count, using: &generator)]
                let value = Decimal(Int.random(in: merchant.range, using: &generator))
                let cents = Decimal(Int.random(in: 0...99, using: &generator)) / 100
                let useCredit = Int.random(in: 0..<10, using: &generator) == 0
                let hour = Double(9 + index * 4) + Double(Int.random(in: 0...3, using: &generator))
                let amount = value + cents
                result.append(Transaction(
                    accountID: useCredit ? creditAccountID : mainAccountID,
                    cardID: useCredit ? creditCardID : mainCardID,
                    title: merchant.name,
                    subtitle: merchant.category.title,
                    amount: Money(-amount, .tjs),
                    date: day.addingTimeInterval(hour * 3600),
                    category: merchant.category,
                    kind: .purchase,
                    status: dayOffset == 0 && index == 0 ? .pending : .completed,
                    cashback: Money(amount * 2 / 100, .tjs).rounded()
                ))
            }

            // Изредка — поездки с долларовой карты и переводы друзьям.
            if dayOffset % 17 == 3 {
                result.append(Transaction(
                    accountID: usdAccountID,
                    cardID: usdCardID,
                    title: "Booking travel",
                    subtitle: "Путешествия",
                    amount: Money(-Decimal(Int.random(in: 45...240, using: &generator)), .usd),
                    date: day.addingTimeInterval(20 * 3600),
                    category: .travel,
                    kind: .purchase
                ))
            }
            if dayOffset % 9 == 2 {
                let contact = contacts[Int.random(in: 0..<contacts.count, using: &generator)]
                let incoming = Int.random(in: 0...1, using: &generator) == 0
                let value = Decimal(Int.random(in: 5...60, using: &generator) * 10)
                result.append(Transaction(
                    accountID: mainAccountID,
                    title: contact.name,
                    subtitle: incoming ? "Входящий перевод" : "Перевод по номеру телефона",
                    amount: Money(incoming ? value : -value, .tjs),
                    date: day.addingTimeInterval(18 * 3600),
                    category: .transfers,
                    kind: incoming ? .income : .transfer
                ))
            }
        }
        return result
            .filter { $0.date <= now }
            .sorted { $0.date > $1.date }
    }

    // MARK: - Справочники

    static let contacts: [Contact] = [
        Contact(name: "Фаррух Рахимов", phone: "992935551122", isFavorite: true),
        Contact(name: "Мадина Каримова", phone: "992918887766", isFavorite: true),
        Contact(name: "Анвар Саидов", phone: "992927773344", isFavorite: true, bankName: "Другой банк"),
        Contact(name: "Зарина Холова", phone: "992901112233"),
        Contact(name: "Шерзод Мирзоев", phone: "992939990011", bankName: "Другой банк"),
        Contact(name: "Нигора Юсупова", phone: "992987654321"),
    ]

    static let providers: [PaymentProvider] = [
        PaymentProvider(id: "tcell", name: "Tcell", category: .mobile, accountFieldTitle: "Номер телефона", accountFieldPlaceholder: "93 123 45 67", isPhoneNumber: true, maxAmount: 5_000),
        PaymentProvider(id: "megafon", name: "MegaFon", category: .mobile, accountFieldTitle: "Номер телефона", accountFieldPlaceholder: "90 123 45 67", isPhoneNumber: true, maxAmount: 5_000),
        PaymentProvider(id: "babilon", name: "Babilon-M", category: .mobile, accountFieldTitle: "Номер телефона", accountFieldPlaceholder: "91 123 45 67", isPhoneNumber: true, maxAmount: 5_000),
        PaymentProvider(id: "zet", name: "ZET-Mobile", category: .mobile, accountFieldTitle: "Номер телефона", accountFieldPlaceholder: "98 123 45 67", isPhoneNumber: true, maxAmount: 5_000),
        PaymentProvider(id: "babilon-t", name: "Babilon-T", category: .internet, accountFieldTitle: "Номер договора", accountFieldPlaceholder: "000123456"),
        PaymentProvider(id: "telecom", name: "Таджиктелеком", category: .internet, accountFieldTitle: "Лицевой счёт", accountFieldPlaceholder: "1234567"),
        PaymentProvider(id: "barqi", name: "Барки Точик", category: .utilities, accountFieldTitle: "Лицевой счёт", accountFieldPlaceholder: "1029384"),
        PaymentProvider(id: "vodokanal", name: "Водоканал", category: .utilities, accountFieldTitle: "Лицевой счёт", accountFieldPlaceholder: "556677"),
        PaymentProvider(id: "gas", name: "Газ", category: .utilities, accountFieldTitle: "Лицевой счёт", accountFieldPlaceholder: "889900"),
        PaymentProvider(id: "tv", name: "Кабельное ТВ", category: .tv, accountFieldTitle: "Номер договора", accountFieldPlaceholder: "TV-12345"),
        PaymentProvider(id: "tax", name: "Налоговый комитет", category: .taxes, accountFieldTitle: "ИНН", accountFieldPlaceholder: "123456789", commissionPercent: Decimal(string: "0.5")!),
        PaymentProvider(id: "fines", name: "Штрафы ГАИ", category: .taxes, accountFieldTitle: "Номер постановления", accountFieldPlaceholder: "0001234567"),
        PaymentProvider(id: "university", name: "Оплата обучения", category: .education, accountFieldTitle: "Номер студента", accountFieldPlaceholder: "ST-2024-001", maxAmount: 100_000),
        PaymentProvider(id: "transport", name: "Транспортная карта", category: .transport, accountFieldTitle: "Номер карты", accountFieldPlaceholder: "0000 0000", maxAmount: 1_000),
        PaymentProvider(id: "gov", name: "Единое окно госуслуг", category: .government, accountFieldTitle: "Номер заявки", accountFieldPlaceholder: "GOV-000123", commissionPercent: 1),
    ]

    static let templates: [PaymentTemplate] = [
        PaymentTemplate(name: "Мой телефон", providerID: "tcell", accountField: "931234567", amount: 100),
        PaymentTemplate(name: "Свет дома", providerID: "barqi", accountField: "1029384", amount: 300),
        PaymentTemplate(name: "Домашний интернет", providerID: "babilon-t", accountField: "000123456", amount: 250),
    ]

    static func makeGoals(now: Date) -> [SavingsGoal] {
        let calendar = Calendar.current
        return [
            SavingsGoal(title: "Отпуск", emoji: "🏖️", target: Money(20_000, .tjs), saved: Money(12_400, .tjs), deadline: calendar.date(byAdding: .month, value: 5, to: now)),
            SavingsGoal(title: "Новый ноутбук", emoji: "💻", target: Money(15_000, .tjs), saved: Money(3_000, .tjs), deadline: calendar.date(byAdding: .month, value: 3, to: now)),
            SavingsGoal(title: "Подушка безопасности", emoji: "🛡️", target: Money(60_000, .tjs), saved: Money(60_000, .tjs)),
        ]
    }

    static func makeRates(using generator: inout SeededGenerator) -> [ExchangeRate] {
        func history(base: Double) -> [Double] {
            var value = base
            return (0..<30).map { _ in
                value += Double(Int.random(in: -20...20, using: &generator)) / 1000 * base / 10
                return value
            }
        }
        return [
            ExchangeRate(currency: .usd, buy: Decimal(string: "10.85")!, sell: Decimal(string: "11.05")!, change: 0.18, history: history(base: 11.0)),
            ExchangeRate(currency: .eur, buy: Decimal(string: "11.70")!, sell: Decimal(string: "12.05")!, change: -0.24, history: history(base: 11.9)),
            ExchangeRate(currency: .rub, buy: Decimal(string: "0.128")!, sell: Decimal(string: "0.139")!, change: 0.05, history: history(base: 0.134)),
        ]
    }

    static func makeNotifications(now: Date) -> [BankNotification] {
        [
            BankNotification(title: "Вход с нового устройства", body: "Выполнен вход в приложение с iPhone. Если это были не вы — заблокируйте доступ в разделе «Безопасность».", date: now.addingTimeInterval(-3600), kind: .security),
            BankNotification(title: "Кешбэк 5% на кафе", body: "До конца месяца повышенный кешбэк в кафе и ресторанах по карте KN Black.", date: now.addingTimeInterval(-86_400), kind: .promo),
            BankNotification(title: "Зачисление зарплаты", body: "На счёт «Основной» поступило 14 500,00 смн.", date: now.addingTimeInterval(-3 * 86_400), kind: .transaction, isRead: true),
            BankNotification(title: "Обновление приложения", body: "Добавили оплату по QR-коду и новые настройки карт.", date: now.addingTimeInterval(-6 * 86_400), kind: .system, isRead: true),
        ]
    }
}
