//
//  ScreenshotTests.swift
//  KNFinanceUITests
//
//  Снимает основные экраны для визуальной проверки и материалов в соцсети.
//

import XCTest

@MainActor final class ScreenshotTests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = true }

  private func shot(_ name: String) {
    let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
    attachment.name = name
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  private func tapIfExists(_ element: XCUIElement, timeout: TimeInterval = 4) {
    if element.waitForExistence(timeout: timeout) { element.tap() }
  }

  private func scroll(_ app: XCUIApplication, up: Bool = true) {
    let low = app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.82))
    let high = app.coordinate(withNormalizedOffset: CGVector(dx: 0.08, dy: 0.25))
    if up {
      low.press(forDuration: 0.05, thenDragTo: high)
    } else {
      high.press(forDuration: 0.05, thenDragTo: low)
    }
  }

  func testScreens() {
    let suite = "shots." + UUID().uuidString
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = suite
    app.launchEnvironment["KN_INTRO_HOLD"] = "1"
    app.launch()
    // Заставка с полностью нарисованным логотипом.
    Thread.sleep(forTimeInterval: 2.6)
    shot("01-Intro")
    app.terminate()

    app.launchEnvironment["KN_INTRO_HOLD"] = nil
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch
    _ = app.staticTexts["balance"].waitForExistence(timeout: 6)
    Thread.sleep(forTimeInterval: 1.6)
    shot("02-Home")
    scroll(app)
    Thread.sleep(forTimeInterval: 0.8)
    shot("03-Home-Scrolled")
    scroll(app, up: false)

    tapIfExists(app.descendants(matching: .any)["cardCarousel"].firstMatch)
    Thread.sleep(forTimeInterval: 1.0)
    shot("04-Card")
    scroll(app)
    Thread.sleep(forTimeInterval: 0.8)
    shot("05-Card-Controls")
    app.navigationBars.buttons.firstMatch.tap()

    tabs.buttons["Платежи"].tap()
    Thread.sleep(forTimeInterval: 1.0)
    shot("06-Payments")
    scroll(app)
    Thread.sleep(forTimeInterval: 0.8)
    shot("07-Payments-Scrolled")
    scroll(app, up: false)
    tapIfExists(app.buttons["payments.topup"])
    let phone = app.textFields["payment.account"]
    if phone.waitForExistence(timeout: 4) {
      phone.tap()
      phone.typeText("931234567")
      let amount = app.textFields["payment.amount"]
      amount.tap()
      amount.typeText("25")
      shot("08-Payment-Form")
      app.buttons["payment.pay"].tap()
      Thread.sleep(forTimeInterval: 1.2)
      shot("09-Payment-Receipt")
      app.buttons["Сохранить как шаблон"].firstMatch.tap()
      app.buttons["Закрыть"].firstMatch.tap()
      Thread.sleep(forTimeInterval: 0.8)
      shot("10-Payments-Template")
    }

    tapIfExists(app.buttons["transfers.own"])
    let own = app.textFields["own.amount"]
    if own.waitForExistence(timeout: 4) {
      own.tap()
      own.typeText("150")
      shot("10b-Own-Transfer")
      app.buttons["own.confirm"].tap()
      Thread.sleep(forTimeInterval: 1.0)
      shot("10c-Own-Done")
      app.buttons["Готово"].firstMatch.tap()
      Thread.sleep(forTimeInterval: 0.6)
    }
    tapIfExists(app.buttons["Новый перевод"])
    if app.buttons["recipient"].waitForExistence(timeout: 4) {
      app.buttons["recipient"].tap()
      app.typeText("120")
      Thread.sleep(forTimeInterval: 0.5)
      shot("10d-Transfer-Form")
      app.buttons["Закрыть"].firstMatch.tap()
      Thread.sleep(forTimeInterval: 0.6)
    }

    tabs.buttons["История"].tap()
    Thread.sleep(forTimeInterval: 1.4)
    shot("11-History")
    tapIfExists(app.buttons["history.analytics"])
    Thread.sleep(forTimeInterval: 1.4)
    shot("12-Analytics")
    app.navigationBars.buttons.firstMatch.tap()

    tabs.buttons["Ещё"].tap()
    Thread.sleep(forTimeInterval: 0.8)
    shot("13-More")
    tapIfExists(app.buttons["Курсы валют"])
    Thread.sleep(forTimeInterval: 1.0)
    shot("14-Rates")
    app.navigationBars.buttons.firstMatch.tap()

    tabs.buttons["Главная"].tap()
    tapIfExists(app.buttons["header.profile"])
    Thread.sleep(forTimeInterval: 0.8)
    shot("15-Profile")
    tapIfExists(app.buttons["profile.security"])
    Thread.sleep(forTimeInterval: 0.6)
    shot("16-Security")
    let toggle = app.switches["security.pin"].firstMatch
    if toggle.waitForExistence(timeout: 3) {
      toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
      _ = app.buttons["2"].firstMatch.waitForExistence(timeout: 4)
      shot("16b-PIN-Setup")
      for digit in [2, 5, 8, 0, 2, 5, 8, 0] {
        app.buttons["\(digit)"].firstMatch.tap()
        Thread.sleep(forTimeInterval: 0.15)
      }
      Thread.sleep(forTimeInterval: 0.8)
      app.terminate()
      app.launch()
      Thread.sleep(forTimeInterval: 3.2)
      shot("17-Lock")
      for digit in [2, 5, 8] { app.buttons["\(digit)"].firstMatch.tap() }
      shot("18-Lock-Entering")
    }
  }
}
