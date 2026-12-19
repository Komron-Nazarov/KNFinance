import Foundation
import Testing
@testable import KNFinance

@MainActor
@Suite("Банковские операции")
struct BankStoreTests {
    private func makeStore() async -> BankStore {
        let store = BankStore(service: MockBankService(latency: .zero))
        await store.load()
        return store
    }

    @Test func loadsSnapshot() async {
        let store = await makeStore()
        #expect(store.loadState == .loaded)
        #expect(store.accounts.count == 5)
        #expect(store.cards.count == 3)
        #expect(!store.transactions.isEmpty)
        #expect(store.primaryAccount?.id == MockData.mainAccountID)
        #expect(store.transactions == store.transactions.sorted { $0.date > $1.date })
    }

    @Test func failedLoadReportsError() async {
        let service = MockBankService(latency: .zero)
        service.shouldFailNextRequest = true
        let store = BankStore(service: service)
        await store.load()
        #expect(store.loadState == .failed(BankError.network.localizedDescription))
    }

    @Test func demoDataIsDeterministic() {
        let now = Date()
        let first = MockData.snapshot(seed: 7, now: now).transactions.map(\.amount)
        let second = MockData.snapshot(seed: 7, now: now).transactions.map(\.amount)
        #expect(first == second)
    }

    @Test func transferBetweenOwnAccountsMovesMoney() async throws {
        let store = await makeStore()
        let before = try #require(store.account(id: MockData.mainAccountID)).balance
        let savingsBefore = try #require(store.account(id: MockData.savingsAccountID)).balance

        let receipt = try await store.transfer(TransferRequest(
            sourceAccountID: MockData.mainAccountID,
            destination: .ownAccount(MockData.savingsAccountID),
            amount: 1_000,
            comment: "На отпуск"
        ))

        #expect(receipt.fee.isZero)
        #expect(store.account(id: MockData.mainAccountID)?.balance == before - Money(1_000))
        #expect(store.account(id: MockData.savingsAccountID)?.balance == savingsBefore + Money(1_000))
        #expect(store.transactions.first?.reference == receipt.transaction.reference)
    }

    @Test func currencyExchangeConvertsAmount() async throws {
        let store = await makeStore()
        let usdBefore = try #require(store.account(id: MockData.usdAccountID)).balance
        let expected = try #require(store.converter.convert(Money(1_105), to: .usd))

        let receipt = try await store.transfer(TransferRequest(
            sourceAccountID: MockData.mainAccountID,
            destination: .ownAccount(MockData.usdAccountID),
            amount: 1_105,
            comment: ""
        ))

        #expect(receipt.transaction.kind == .exchange)
        #expect(store.account(id: MockData.usdAccountID)?.balance == usdBefore + expected)
    }

    @Test func cardTransferChargesFee() async throws {
        let store = await makeStore()
        let before = try #require(store.account(id: MockData.mainAccountID)).balance
        let request = TransferRequest(
            sourceAccountID: MockData.mainAccountID,
            destination: .card(number: "4111111111111111"),
            amount: 100,
            comment: ""
        )
        #expect(store.fee(for: request) == Money(3), "Минимальная комиссия 3 смн")

        let big = TransferRequest(sourceAccountID: MockData.mainAccountID, destination: .card(number: "4111111111111111"), amount: 1_000, comment: "")
        #expect(store.fee(for: big) == Money(10))

        try await store.transfer(request)
        #expect(store.account(id: MockData.mainAccountID)?.balance == before - Money(103))
    }

    @Test func phoneTransferInsideBankIsFree() async {
        let store = await makeStore()
        let internalRequest = TransferRequest(sourceAccountID: MockData.mainAccountID, destination: .phone("992935551122", name: nil), amount: 1_000, comment: "")
        let externalRequest = TransferRequest(sourceAccountID: MockData.mainAccountID, destination: .phone("992927773344", name: nil), amount: 1_000, comment: "")
        #expect(store.fee(for: internalRequest).isZero)
        #expect(store.fee(for: externalRequest) == Money(5))
    }

    @Test func validationErrors() async {
        let store = await makeStore()
        let main = MockData.mainAccountID

        #expect(throws: BankError.invalidAmount) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .ownAccount(MockData.savingsAccountID), amount: 0, comment: ""))
        }
        #expect(throws: BankError.sameAccount) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .ownAccount(main), amount: 10, comment: ""))
        }
        #expect(throws: BankError.insufficientFunds) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .phone("992935551122", name: nil), amount: 30_000, comment: ""))
        }
        #expect(throws: BankError.invalidCardNumber) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .card(number: "4111111111111112"), amount: 10, comment: ""))
        }
        #expect(throws: BankError.invalidPhone) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .phone("123", name: nil), amount: 10, comment: ""))
        }
        #expect(throws: BankError.debitNotAllowed) {
            try store.validate(TransferRequest(sourceAccountID: MockData.depositAccountID, destination: .ownAccount(main), amount: 10, comment: ""))
        }
        #expect(throws: BankError.limitExceeded(Money(BankStore.singleOperationLimit))) {
            try store.validate(TransferRequest(sourceAccountID: main, destination: .ownAccount(MockData.savingsAccountID), amount: 60_000, comment: ""))
        }
    }

    @Test func creditLimitCountsAsAvailable() async throws {
        let store = await makeStore()
        let credit = try #require(store.account(id: MockData.creditAccountID))
        #expect(credit.available == Money(16_800))
        try store.validate(TransferRequest(sourceAccountID: credit.id, destination: .phone("992935551122", name: nil), amount: 16_000, comment: ""))
    }

    @Test func servicePayment() async throws {
        let store = await makeStore()
        let provider = try #require(store.provider(id: "tax"))
        let before = try #require(store.account(id: MockData.mainAccountID)).balance
        let request = PaymentRequest(sourceAccountID: MockData.mainAccountID, provider: provider, accountField: "123456789", amount: 1_000)

        #expect(store.fee(for: request) == Money(5))
        let receipt = try await store.pay(request)

        #expect(receipt.transaction.title == provider.name)
        #expect(store.account(id: MockData.mainAccountID)?.balance == before - Money(1_005))
    }

    @Test func paymentValidation() async throws {
        let store = await makeStore()
        let mobile = try #require(store.provider(id: "tcell"))
        #expect(throws: BankError.invalidPhone) {
            try store.validate(PaymentRequest(sourceAccountID: MockData.mainAccountID, provider: mobile, accountField: "12", amount: 10))
        }
        #expect(throws: BankError.amountOutOfRange(min: Money(1), max: Money(5_000))) {
            try store.validate(PaymentRequest(sourceAccountID: MockData.mainAccountID, provider: mobile, accountField: "931234567", amount: 6_000))
        }
    }

    @Test func freezeCard() async throws {
        let store = await makeStore()
        let unread = store.unreadNotificationsCount
        try await store.setCardFrozen(MockData.mainCardID, frozen: true)
        #expect(store.card(id: MockData.mainCardID)?.isFrozen == true)
        #expect(store.unreadNotificationsCount == unread + 1)
        try await store.setCardFrozen(MockData.mainCardID, frozen: false)
        #expect(store.card(id: MockData.mainCardID)?.isFrozen == false)
    }

    @Test func issueVirtualCard() async throws {
        let store = await makeStore()
        let card = try await store.issueVirtualCard(for: MockData.mainAccountID)
        #expect(card.kind == .virtual)
        #expect(Validators.isValidCardNumber(card.number))
        #expect(store.cards(for: MockData.mainAccountID).contains(card))
    }

    @Test func goalTopUp() async throws {
        let store = await makeStore()
        let goal = try #require(store.goals.first)
        try store.topUp(goalID: goal.id, amount: 500, from: MockData.mainAccountID)
        #expect(store.goals.first?.saved == goal.saved + Money(500))
        #expect(throws: BankError.insufficientFunds) {
            try store.topUp(goalID: goal.id, amount: 1_000_000, from: MockData.mainAccountID)
        }
    }

    @Test func notifications() async {
        let store = await makeStore()
        #expect(store.unreadNotificationsCount > 0)
        store.markAllNotificationsRead()
        #expect(store.unreadNotificationsCount == 0)
    }

    @Test func spendingAnalytics() async {
        let store = await makeStore()
        let interval = DateInterval(start: .distantPast, end: .distantFuture)
        let spending = store.spendingByCategory(in: interval)
        #expect(!spending.isEmpty)
        #expect(spending.allSatisfy { $0.category.isSpending && $0.total.isPositive })
        #expect(spending == spending.sorted { $0.total.amount > $1.total.amount })

        let months = store.monthlySummaries(months: 3)
        #expect(months.count == 3)
        #expect(months == months.sorted { $0.month < $1.month })
    }

    @Test func resetClearsData() async {
        let store = await makeStore()
        store.reset()
        #expect(store.accounts.isEmpty)
        #expect(store.loadState == .idle)
    }
}
