import Foundation
import Observation

/// Траты по категории за период — для аналитики.
nonisolated struct CategorySpending: Identifiable, Hashable, Sendable {
    var category: TransactionCategory
    var total: Money
    var count: Int
    var id: TransactionCategory { category }
}

/// Доходы и расходы за месяц.
nonisolated struct MonthlySummary: Identifiable, Hashable, Sendable {
    var month: Date
    var income: Money
    var expenses: Money
    var id: Date { month }
}

/// Единый источник правды для банковских данных и операций.
@Observable
final class BankStore {
    enum LoadState: Equatable {
        case idle
        case loading
        case loaded
        case failed(String)
    }

    /// Максимальная сумма одной операции в сомони.
    static let singleOperationLimit: Decimal = 50_000

    private(set) var loadState: LoadState = .idle
    private(set) var profile: UserProfile?
    private(set) var accounts: [Account] = []
    private(set) var cards: [Card] = []
    private(set) var transactions: [Transaction] = []
    private(set) var contacts: [Contact] = []
    private(set) var providers: [PaymentProvider] = []
    private(set) var templates: [PaymentTemplate] = []
    private(set) var goals: [SavingsGoal] = []
    private(set) var rates: [ExchangeRate] = []
    private(set) var notifications: [BankNotification] = []
    private(set) var lastUpdated: Date?

    @ObservationIgnored let service: BankServicing

    init(service: BankServicing) {
        self.service = service
    }

    // MARK: - Загрузка

    func loadIfNeeded() async {
        guard loadState == .idle else { return }
        await load()
    }

    func load() async {
        if accounts.isEmpty { loadState = .loading }
        do {
            apply(try await service.loadSnapshot())
            loadState = .loaded
        } catch {
            loadState = .failed(error.localizedDescription)
        }
    }

    func apply(_ snapshot: BankSnapshot) {
        profile = snapshot.profile
        accounts = snapshot.accounts
        cards = snapshot.cards
        transactions = snapshot.transactions.sorted { $0.date > $1.date }
        contacts = snapshot.contacts
        providers = snapshot.providers
        templates = snapshot.templates
        goals = snapshot.goals
        rates = snapshot.rates
        notifications = snapshot.notifications.sorted { $0.date > $1.date }
        lastUpdated = .now
    }

    func reset() {
        loadState = .idle
        profile = nil
        accounts = []
        cards = []
        transactions = []
        contacts = []
        providers = []
        templates = []
        goals = []
        rates = []
        notifications = []
        lastUpdated = nil
    }

    // MARK: - Выборки

    var converter: CurrencyConverter { CurrencyConverter(rates: rates) }

    var primaryAccount: Account? { accounts.first(where: \.isPrimary) ?? accounts.first }

    /// Счета, с которых можно платить.
    var debitableAccounts: [Account] { accounts.filter(\.allowsDebit) }

    /// Общий баланс в сомони (собственные средства, без кредитного лимита).
    var totalBalance: Money {
        converter.total(of: accounts.map(\.balance), in: .tjs)
    }

    var unreadNotificationsCount: Int { notifications.filter { !$0.isRead }.count }

    var favoriteContacts: [Contact] { contacts.filter(\.isFavorite) }

    func account(id: UUID) -> Account? { accounts.first { $0.id == id } }

    func card(id: UUID) -> Card? { cards.first { $0.id == id } }

    func provider(id: String) -> PaymentProvider? { providers.first { $0.id == id } }

    func cards(for accountID: UUID) -> [Card] { cards.filter { $0.accountID == accountID } }

    func transactions(forAccount accountID: UUID) -> [Transaction] {
        transactions.filter { $0.accountID == accountID }
    }

    func transactions(forCard cardID: UUID) -> [Transaction] {
        transactions.filter { $0.cardID == cardID }
    }

    /// Расходы по категориям за интервал, в сомони, по убыванию.
    func spendingByCategory(in interval: DateInterval) -> [CategorySpending] {
        var totals: [TransactionCategory: (Decimal, Int)] = [:]
        for transaction in transactions where interval.contains(transaction.date)
            && transaction.amount.isNegative
            && transaction.category.isSpending
            && transaction.status != .declined {
            let value = converter.total(of: [transaction.amount.magnitude], in: .tjs).amount
            let current = totals[transaction.category] ?? (0, 0)
            totals[transaction.category] = (current.0 + value, current.1 + 1)
        }
        return totals
            .map { CategorySpending(category: $0.key, total: Money($0.value.0, .tjs), count: $0.value.1) }
            .sorted { $0.total.amount > $1.total.amount }
    }

    /// Доходы и расходы по месяцам за последние `months` месяцев (включая текущий), от старых к новым.
    func monthlySummaries(months: Int, now: Date = .now, calendar: Calendar = .current) -> [MonthlySummary] {
        guard let currentMonth = calendar.dateInterval(of: .month, for: now)?.start else { return [] }
        return (0..<months).reversed().compactMap { offset in
            guard let start = calendar.date(byAdding: .month, value: -offset, to: currentMonth),
                  let interval = calendar.dateInterval(of: .month, for: start)
            else { return nil }
            var income: Decimal = 0
            var expenses: Decimal = 0
            for transaction in transactions where interval.contains(transaction.date) && transaction.status != .declined {
                let value = converter.total(of: [transaction.amount], in: .tjs).amount
                if transaction.kind == .income {
                    income += value
                } else if transaction.category.isSpending {
                    expenses -= value
                }
            }
            return MonthlySummary(month: interval.start, income: Money(income, .tjs), expenses: Money(expenses, .tjs))
        }
    }

    // MARK: - Комиссии и проверки

    func fee(for request: TransferRequest) -> Money {
        let currency = account(id: request.sourceAccountID)?.currency ?? .tjs
        switch request.destination {
        case .ownAccount:
            return .zero(currency)
        case .phone(let phone, _):
            // Внутри банка бесплатно, в другие банки — 0,5%.
            let isInternal = contacts.first { $0.phone == PhoneFormatter.normalize(phone) }?.bankName == "KN Finance"
            return isInternal ? .zero(currency) : Money(request.amount * Decimal(string: "0.005")!, currency).rounded()
        case .card:
            // 1%, минимум 3 сомони.
            let fee = Money(request.amount / 100, currency).rounded()
            let minimum = Money(3, currency)
            return currency == .tjs && fee < minimum ? minimum : fee
        }
    }

    func fee(for request: PaymentRequest) -> Money {
        let currency = account(id: request.sourceAccountID)?.currency ?? .tjs
        return Money(request.amount * request.provider.commissionPercent / 100, currency).rounded()
    }

    /// Проверяет перевод до отправки в банк.
    func validate(_ request: TransferRequest) throws {
        guard request.amount > 0 else { throw BankError.invalidAmount }
        guard let source = account(id: request.sourceAccountID) else { throw BankError.accountNotFound }
        guard source.allowsDebit else { throw BankError.debitNotAllowed }
        try checkLimit(Money(request.amount, source.currency))
        switch request.destination {
        case .ownAccount(let destinationID):
            guard destinationID != source.id else { throw BankError.sameAccount }
            guard let destination = account(id: destinationID) else { throw BankError.accountNotFound }
            guard converter.convert(Money(request.amount, source.currency), to: destination.currency) != nil else {
                throw BankError.conversionUnavailable
            }
        case .card(let number):
            guard Validators.isValidCardNumber(number) else { throw BankError.invalidCardNumber }
        case .phone(let phone, _):
            guard Validators.isValidPhone(phone) else { throw BankError.invalidPhone }
        }
        let total = Money(request.amount, source.currency) + fee(for: request)
        guard total.amount <= source.available.amount else { throw BankError.insufficientFunds }
    }

    func validate(_ request: PaymentRequest) throws {
        guard request.amount > 0 else { throw BankError.invalidAmount }
        guard let source = account(id: request.sourceAccountID) else { throw BankError.accountNotFound }
        guard source.allowsDebit else { throw BankError.debitNotAllowed }
        let provider = request.provider
        if provider.isPhoneNumber {
            guard Validators.isValidPhone(request.accountField) else { throw BankError.invalidPhone }
        } else {
            guard request.accountField.trimmingCharacters(in: .whitespaces).count >= 4 else { throw BankError.invalidRequisite }
        }
        let amountInTJS = converter.convert(Money(request.amount, source.currency), to: .tjs)?.amount ?? request.amount
        guard amountInTJS >= provider.minAmount, amountInTJS <= provider.maxAmount else {
            throw BankError.amountOutOfRange(min: Money(provider.minAmount, .tjs), max: Money(provider.maxAmount, .tjs))
        }
        let total = Money(request.amount, source.currency) + fee(for: request)
        guard total.amount <= source.available.amount else { throw BankError.insufficientFunds }
    }

    private func checkLimit(_ money: Money) throws {
        let limit = Money(Self.singleOperationLimit, .tjs)
        let inTJS = converter.convert(money, to: .tjs) ?? money
        if inTJS.amount > limit.amount { throw BankError.limitExceeded(limit) }
    }

    // MARK: - Операции

    /// Выполняет перевод и возвращает квитанцию.
    @discardableResult
    func transfer(_ request: TransferRequest) async throws -> Receipt {
        try validate(request)
        let reference = try await service.submitTransfer(request)
        // Повторно проверяем после сетевого запроса: состояние могло измениться.
        try validate(request)

        guard let source = account(id: request.sourceAccountID) else { throw BankError.accountNotFound }
        let amount = Money(request.amount, source.currency)
        let feeAmount = fee(for: request)
        adjustBalance(of: source.id, by: -(amount + feeAmount))

        let title: String
        let category: TransactionCategory
        var kind: Transaction.Kind = .transfer
        switch request.destination {
        case .ownAccount(let destinationID):
            guard let destination = account(id: destinationID),
                  let credited = converter.convert(amount, to: destination.currency)
            else { throw BankError.conversionUnavailable }
            adjustBalance(of: destination.id, by: credited)
            let isExchange = destination.currency != source.currency
            kind = isExchange ? .exchange : .transfer
            title = isExchange ? "Обмен валюты" : "Перевод на «\(destination.name)»"
            category = .transfers
            insert(Transaction(
                accountID: destination.id,
                title: isExchange ? "Обмен валюты" : "Перевод с «\(source.name)»",
                subtitle: request.comment.isEmpty ? nil : request.comment,
                amount: credited,
                category: .transfers,
                kind: isExchange ? .exchange : .income,
                reference: reference
            ))
        case .card, .phone:
            title = request.destination.title
            category = .transfers
        }

        let transaction = Transaction(
            accountID: source.id,
            title: title,
            subtitle: request.comment.isEmpty ? nil : request.comment,
            amount: -amount,
            category: category,
            kind: kind,
            reference: reference
        )
        insert(transaction)
        return Receipt(transaction: transaction, fee: feeAmount, recipient: recipientTitle(for: request.destination))
    }

    /// Выполняет оплату услуг и возвращает квитанцию.
    @discardableResult
    func pay(_ request: PaymentRequest) async throws -> Receipt {
        try validate(request)
        let reference = try await service.submitPayment(request)
        try validate(request)

        guard let source = account(id: request.sourceAccountID) else { throw BankError.accountNotFound }
        let amount = Money(request.amount, source.currency)
        let feeAmount = fee(for: request)
        adjustBalance(of: source.id, by: -(amount + feeAmount))

        let requisite = request.provider.isPhoneNumber ? PhoneFormatter.format(request.accountField) : request.accountField
        let transaction = Transaction(
            accountID: source.id,
            title: request.provider.name,
            subtitle: requisite,
            amount: -amount,
            category: request.provider.category.transactionCategory,
            kind: .payment,
            reference: reference
        )
        insert(transaction)
        return Receipt(transaction: transaction, fee: feeAmount, recipient: "\(request.provider.name) • \(requisite)")
    }

    private func recipientTitle(for destination: TransferDestination) -> String {
        switch destination {
        case .ownAccount(let id): account(id: id)?.name ?? "Свой счёт"
        case .card(let number): CardNumberFormatter.masked(number)
        case .phone(let phone, let name): [name, PhoneFormatter.format(phone)].compactMap { $0 }.joined(separator: " • ")
        }
    }

    private func adjustBalance(of accountID: UUID, by delta: Money) {
        guard let index = accounts.firstIndex(where: { $0.id == accountID }) else { return }
        accounts[index].balance = accounts[index].balance + delta
    }

    private func insert(_ transaction: Transaction) {
        transactions.insert(transaction, at: 0)
    }

    // MARK: - Карты

    func updateCard(_ card: Card) async throws {
        let saved = try await service.updateCard(card)
        guard let index = cards.firstIndex(where: { $0.id == saved.id }) else { return }
        cards[index] = saved
    }

    func setCardFrozen(_ cardID: UUID, frozen: Bool) async throws {
        guard var updated = card(id: cardID) else { return }
        updated.isFrozen = frozen
        try await updateCard(updated)
        notify(
            title: frozen ? "Карта заблокирована" : "Карта разблокирована",
            body: "\(updated.title) \(updated.maskedNumber)",
            kind: .security
        )
    }

    /// Выпускает виртуальную карту к счёту.
    @discardableResult
    func issueVirtualCard(for accountID: UUID) async throws -> Card {
        guard account(id: accountID)?.allowsDebit == true else { throw BankError.accountNotFound }
        let tail = String(format: "%04d", Int.random(in: 0...9999))
        let expiry = Calendar.current.date(byAdding: .year, value: 3, to: .now) ?? .now
        let card = Card(
            accountID: accountID,
            title: "Виртуальная",
            holderName: profile.map { "\($0.firstName) \($0.lastName)".uppercased() } ?? "KN CLIENT",
            number: MockData.luhnNumber(prefix: "4400439", length: 16, tail: tail),
            expiryMonth: Calendar.current.component(.month, from: expiry),
            expiryYear: Calendar.current.component(.year, from: expiry),
            network: .visa,
            kind: .virtual,
            design: .emerald,
            isContactlessEnabled: false
        )
        let saved = try await service.updateCard(card)
        cards.append(saved)
        notify(title: "Виртуальная карта выпущена", body: "Карта \(saved.maskedNumber) готова к оплате онлайн.", kind: .system)
        return saved
    }

    // MARK: - Шаблоны

    func addTemplate(_ template: PaymentTemplate) {
        templates.append(template)
    }

    func deleteTemplates(at offsets: IndexSet) {
        for index in offsets.sorted(by: >) where templates.indices.contains(index) {
            templates.remove(at: index)
        }
    }

    // MARK: - Цели

    func addGoal(_ goal: SavingsGoal) {
        goals.append(goal)
    }

    /// Пополняет цель со счёта (в сомони).
    func topUp(goalID: UUID, amount: Decimal, from accountID: UUID) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard let goalIndex = goals.firstIndex(where: { $0.id == goalID }) else { return }
        guard let source = account(id: accountID), source.allowsDebit else { throw BankError.accountNotFound }
        let money = Money(amount, source.currency)
        guard let converted = converter.convert(money, to: goals[goalIndex].target.currency) else {
            throw BankError.conversionUnavailable
        }
        guard money.amount <= source.available.amount else { throw BankError.insufficientFunds }
        adjustBalance(of: source.id, by: -money)
        goals[goalIndex].saved = goals[goalIndex].saved + converted
        insert(Transaction(
            accountID: source.id,
            title: "Пополнение цели «\(goals[goalIndex].title)»",
            amount: -money,
            category: .transfers,
            kind: .transfer
        ))
    }

    func deleteGoal(_ goalID: UUID) {
        goals.removeAll { $0.id == goalID }
    }

    // MARK: - Уведомления

    func markAllNotificationsRead() {
        for index in notifications.indices {
            notifications[index].isRead = true
        }
    }

    func markRead(_ notificationID: UUID) {
        guard let index = notifications.firstIndex(where: { $0.id == notificationID }) else { return }
        notifications[index].isRead = true
    }

    func notify(title: String, body: String, kind: BankNotification.Kind) {
        notifications.insert(BankNotification(title: title, body: body, kind: kind), at: 0)
    }
}
