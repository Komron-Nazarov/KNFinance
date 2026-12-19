import XCTest

/// Сквозные сценарии: онбординг → вход по SMS → создание PIN → главная → перевод.
final class KNFinanceUITests: XCTestCase {
    private var app: XCUIApplication!

    @MainActor
    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = ["-ui-testing"]
        app.launch()
    }

    @MainActor
    private func enterPIN(_ pin: String) {
        for digit in pin {
            app.buttons[String(digit)].firstMatch.tap()
        }
    }

    @MainActor
    private func signIn() {
        let skip = app.buttons["onboarding.skip"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5))
        skip.tap()

        let phone = app.textFields["signin.phone"]
        XCTAssertTrue(phone.waitForExistence(timeout: 5))
        phone.tap()
        phone.typeText("931234567")
        app.buttons["signin.continue"].tap()

        let otp = app.textFields["signin.otp"]
        XCTAssertTrue(otp.waitForExistence(timeout: 5))
        otp.tap()
        otp.typeText("123456")

        XCTAssertTrue(app.staticTexts["Придумайте PIN-код"].waitForExistence(timeout: 5))
        enterPIN("2580")
        XCTAssertTrue(app.staticTexts["Повторите PIN-код"].waitForExistence(timeout: 5))
        enterPIN("2580")
    }

    @MainActor
    func testSignInAndSeeHome() throws {
        signIn()
        XCTAssertTrue(app.staticTexts["home.totalBalance"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Последние операции"].exists)
    }

    @MainActor
    func testTransferByPhone() throws {
        signIn()
        let transfer = app.buttons["home.transfer"]
        XCTAssertTrue(transfer.waitForExistence(timeout: 10))
        transfer.tap()

        let phone = app.textFields["transfer.phone"]
        XCTAssertTrue(phone.waitForExistence(timeout: 5))
        phone.tap()
        phone.typeText("935551122")

        let amount = app.textFields["amount.field"]
        amount.tap()
        amount.typeText("150")

        app.buttons["transfer.continue"].tap()
        let confirm = app.buttons["transfer.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        XCTAssertTrue(app.buttons["receipt.done"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testLaunchPerformance() throws {
        measure(metrics: [XCTApplicationLaunchMetric()]) {
            XCUIApplication().launch()
        }
    }
}
