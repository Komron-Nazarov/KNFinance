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

  func testScreens() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "shots." + UUID().uuidString
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch

    // Заставка с логотипом.
    Thread.sleep(forTimeInterval: 0.7)
    shot("01-Intro")
    _ = app.staticTexts["balance"].waitForExistence(timeout: 6)
    Thread.sleep(forTimeInterval: 1.6)
    shot("02-Home")
    app.swipeUp()
    Thread.sleep(forTimeInterval: 0.6)
    shot("03-Home-Scrolled")
    app.swipeDown()

    tapIfExists(app.descendants(matching: .any)["cardCarousel"].firstMatch)
    Thread.sleep(forTimeInterval: 1.0)
    shot("04-Card")
    app.swipeUp()
    Thread.sleep(forTimeInterval: 0.5)
    shot("05-Card-Controls")
    app.navigationBars.buttons.firstMatch.tap()

    tabs.buttons["Платежи"].tap()
    Thread.sleep(forTimeInterval: 1.0)
    shot("06-Payments")
    app.swipeUp()
    Thread.sleep(forTimeInterval: 0.5)
    shot("07-Payments-Scrolled")
    app.swipeDown()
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
      _ = app.buttons["pin.2"].firstMatch.waitForExistence(timeout: 4)
      shot("16b-PIN-Setup")
      for digit in [2, 5, 8, 0, 2, 5, 8, 0] {
        app.buttons["pin.\(digit)"].firstMatch.tap()
      }
      Thread.sleep(forTimeInterval: 0.8)
      app.terminate()
      app.launch()
      Thread.sleep(forTimeInterval: 3.2)
      shot("17-Lock")
      for digit in [2, 5, 8] { app.buttons["pin.\(digit)"].firstMatch.tap() }
      shot("18-Lock-Entering")
    }
  }
}
