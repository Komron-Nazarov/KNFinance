import Foundation
import Testing
@testable import KNFinance

@Suite("Деньги и форматирование")
struct MoneyAndFormattingTests {
    private func normalized(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    @Test func arithmetic() {
        let a = Money(Decimal(string: "10.10")!, .tjs)
        let b = Money(Decimal(string: "0.20")!, .tjs)
        #expect((a + b).amount == Decimal(string: "10.30")!)
        #expect((a - b).amount == Decimal(string: "9.90")!)
        #expect((-a).amount == Decimal(string: "-10.10")!)
        #expect((a * 3).amount == Decimal(string: "30.30")!)
        #expect(b < a)
    }

    @Test func decimalAvoidsFloatingPointErrors() {
        let sum = (0..<10).reduce(Money.zero()) { partial, _ in partial + Money(Decimal(string: "0.1")!) }
        #expect(sum.amount == 1)
    }

    @Test func bankersRounding() {
        #expect(Money(Decimal(string: "2.345")!).rounded().amount == Decimal(string: "2.34")!)
        #expect(Money(Decimal(string: "2.355")!).rounded().amount == Decimal(string: "2.36")!)
    }

    @Test func formatting() {
        #expect(normalized(Money(Decimal(string: "1234.5")!, .tjs).formatted()) == "1 234,50 смн")
        #expect(normalized(Money(-50, .usd).formatted()) == "−50,00 $")
        #expect(normalized(Money(15, .eur).formatted(showSign: true)) == "+15,00 €")
        #expect(normalized(Money(Decimal(string: "999.99")!, .rub).formatted(hideFraction: true)) == "1 000 ₽")
    }

    @Test func cardNumberFormatting() {
        #expect(CardNumberFormatter.format("4400123412341234") == "4400 1234 1234 1234")
        #expect(CardNumberFormatter.format("4400 12") == "4400 12")
        #expect(CardNumberFormatter.masked("4400 1234 1234 9876") == "•••• 9876")
        #expect(CardNumberFormatter.digits("44-00 12") == "440012")
    }

    @Test func phoneFormatting() {
        #expect(PhoneFormatter.normalize("93 123 45 67") == "992931234567")
        #expect(PhoneFormatter.normalize("+992 93 123 45 67") == "992931234567")
        #expect(PhoneFormatter.format("931234567") == "+992 93 123 45 67")
        #expect(PhoneFormatter.formatLocalInput("931234567") == "93 123 45 67")
        #expect(PhoneFormatter.formatLocalInput("992931234567") == "93 123 45 67")
        #expect(PhoneFormatter.formatLocalInput("9312") == "93 12")
    }

    @Test(arguments: [
        ("100", Decimal(100)),
        ("1 250,5", Decimal(string: "1250.5")!),
        ("0.99", Decimal(string: "0.99")!),
        ("12,34", Decimal(string: "12.34")!),
    ])
    func amountParsing(input: String, expected: Decimal) {
        #expect(AmountParser.parse(input) == expected)
    }

    @Test(arguments: ["", "abc", "1,2,3", "10.999", "-5"])
    func invalidAmountsAreRejected(input: String) {
        #expect(AmountParser.parse(input) == nil)
    }

    @Test func amountInputSanitizing() {
        #expect(AmountParser.sanitizeInput("12a3") == "123")
        #expect(AmountParser.sanitizeInput("12.345") == "12,34")
        #expect(AmountParser.sanitizeInput(",5") == "0,5")
        #expect(AmountParser.sanitizeInput("1,2,3") == "1,23")
    }
}

@Suite("Валидация")
struct ValidatorTests {
    @Test(arguments: ["4111 1111 1111 1111", "5555555555554444", "4000056655665556"])
    func validCards(number: String) {
        #expect(Validators.isValidCardNumber(number))
    }

    @Test(arguments: ["4111 1111 1111 1112", "1234", "", "abcd efgh ijkl mnop"])
    func invalidCards(number: String) {
        #expect(!Validators.isValidCardNumber(number))
    }

    @Test func phones() {
        #expect(Validators.isValidPhone("93 123 45 67"))
        #expect(Validators.isValidPhone("+992931234567"))
        #expect(!Validators.isValidPhone("12345"))
        #expect(!Validators.isValidPhone("+7 999 123 45 67"))
    }

    @Test func pinStrength() {
        #expect(Validators.isStrongPIN("2580"))
        #expect(Validators.isStrongPIN("1357"))
        #expect(!Validators.isStrongPIN("1111"))
        #expect(!Validators.isStrongPIN("1234"))
        #expect(!Validators.isStrongPIN("9876"))
        #expect(!Validators.isStrongPIN("12a4"))
        #expect(!Validators.isStrongPIN("123"))
    }

    @Test func emails() {
        #expect(Validators.isValidEmail("client@knfinance.tj"))
        #expect(!Validators.isValidEmail("client@"))
        #expect(!Validators.isValidEmail("no at sign.com"))
    }

    @Test func demoCardsPassLuhn() {
        for card in MockData.makeCards() {
            #expect(Validators.isValidCardNumber(card.number), "\(card.title) должна проходить проверку Луна")
            #expect(card.number.count == 16)
        }
    }
}

@Suite("Конвертация валют")
struct CurrencyConverterTests {
    private let converter = CurrencyConverter(rates: [
        ExchangeRate(currency: .usd, buy: 10, sell: 11, change: 0, history: []),
        ExchangeRate(currency: .eur, buy: 12, sell: 13, change: 0, history: []),
    ])

    @Test func sameCurrencyIsUnchanged() {
        #expect(converter.convert(Money(100, .tjs), to: .tjs) == Money(100, .tjs))
    }

    @Test func buyingForeignCurrencyUsesSellRate() {
        #expect(converter.convert(Money(110, .tjs), to: .usd) == Money(10, .usd))
    }

    @Test func sellingForeignCurrencyUsesBuyRate() {
        #expect(converter.convert(Money(10, .usd), to: .tjs) == Money(100, .tjs))
    }

    @Test func crossRateGoesThroughSomoni() {
        // 13 USD → 130 TJS → 10 EUR
        #expect(converter.convert(Money(13, .usd), to: .eur) == Money(10, .eur))
    }

    @Test func missingRateReturnsNil() {
        #expect(converter.convert(Money(10, .rub), to: .tjs) == nil)
    }

    @Test func totalUsesMidRate() {
        let total = converter.total(of: [Money(100, .tjs), Money(10, .usd)], in: .tjs)
        #expect(total == Money(Decimal(string: "205")!, .tjs))
    }
}

@Suite("QR-коды")
struct QRCodeParserTests {
    @Test func paymentLink() {
        #expect(QRCodeParser.parse("knpay://pay?provider=tcell&account=931234567") == .payment(providerID: "tcell"))
    }

    @Test func transferLinkWithCardAndAmount() {
        let action = QRCodeParser.parse("knpay://transfer?card=4111111111111111&amount=150,50")
        guard case .transfer(let preset) = action else {
            Issue.record("Ожидался перевод")
            return
        }
        #expect(preset.mode == .card)
        #expect(preset.cardNumber == "4111111111111111")
        #expect(preset.amount == Decimal(string: "150.5"))
    }

    @Test func plainCardNumber() {
        #expect(QRCodeParser.parse("4111 1111 1111 1111") == .transfer(TransferPreset(mode: .card, cardNumber: "4111111111111111")))
    }

    @Test func garbageIsRejected() {
        #expect(QRCodeParser.parse("hello") == nil)
        #expect(QRCodeParser.parse("https://example.com") == nil)
    }
}
