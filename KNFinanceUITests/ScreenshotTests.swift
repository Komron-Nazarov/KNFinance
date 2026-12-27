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

  private func tabButton(_ tabs: XCUIElement, _ name: String) {
    tapIfExists(tabs.buttons[name], timeout: 3)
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
    app.launchEnvironment["KN_UI_CONSENT"] = "1"
    app.launch()
    _ = app.buttons["Продолжить"].waitForExistence(timeout: 6)
    shot("01b-Consent")
    app.terminate()

    app.launchEnvironment["KN_UI_CONSENT"] = nil
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch
    _ = app.staticTexts["balance"].waitForExistence(timeout: 6)
    // Снимки с историей за три месяца.
    tapIfExists(app.buttons["header.profile"])
    tapIfExists(app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Демо-настройки'")).firstMatch)
    tapIfExists(app.buttons["demo.showcase"])
    tapIfExists(app.buttons["Заменить"])
    tapIfExists(app.navigationBars["Профиль"].buttons["Назад"])
    Thread.sleep(forTimeInterval: 1.6)
    shot("02-Home")
    let theme = app.descendants(matching: .any)["home.theme"].firstMatch
    tapIfExists(theme)
    Thread.sleep(forTimeInterval: 1.0)
    shot("02b-Home-Switched")
    tapIfExists(theme)
    Thread.sleep(forTimeInterval: 0.6)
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
    tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)

    tabButton(tabs, "Платежи")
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
      tapIfExists(app.buttons["payment.pay"].firstMatch, timeout: 2)
      Thread.sleep(forTimeInterval: 1.2)
      shot("09-Payment-Receipt")
      tapIfExists(app.buttons["Сохранить как шаблон"].firstMatch, timeout: 2)
      tapIfExists(app.buttons["Закрыть"].firstMatch, timeout: 2)
      Thread.sleep(forTimeInterval: 0.8)
      shot("10-Payments-Template")
    }

    tapIfExists(app.buttons["transfers.own"])
    let own = app.textFields["own.amount"]
    if own.waitForExistence(timeout: 4) {
      own.tap()
      own.typeText("150")
      shot("10b-Own-Transfer")
      tapIfExists(app.buttons["own.confirm"].firstMatch, timeout: 2)
      Thread.sleep(forTimeInterval: 1.0)
      shot("10c-Own-Done")
      tapIfExists(app.buttons["Готово"].firstMatch, timeout: 2)
      Thread.sleep(forTimeInterval: 0.6)
    }
    tapIfExists(app.buttons["Новый перевод"])
    if app.buttons["recipient"].waitForExistence(timeout: 4) {
      tapIfExists(app.buttons["recipient"].firstMatch, timeout: 2)
      app.typeText("120")
      Thread.sleep(forTimeInterval: 0.5)
      shot("10d-Transfer-Form")
      tapIfExists(app.buttons["Закрыть"].firstMatch, timeout: 2)
      Thread.sleep(forTimeInterval: 0.6)
    }

    tabButton(tabs, "История")
    Thread.sleep(forTimeInterval: 1.4)
    shot("11-History")
    tapIfExists(app.buttons["history.analytics"])
    Thread.sleep(forTimeInterval: 1.4)
    shot("12-Analytics")
    tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)

    tabButton(tabs, "Ещё")
    Thread.sleep(forTimeInterval: 0.8)
    shot("13-More")
    tapIfExists(app.buttons["Курсы валют"])
    Thread.sleep(forTimeInterval: 1.0)
    shot("14-Rates")
    tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)
    for (name, title) in [("Копилка", "14b-Piggy"), ("Разделить счёт", "14c-Split"),
                          ("Личный журнал", "14d-Journal")] {
      tapIfExists(app.buttons[name])
      Thread.sleep(forTimeInterval: 1.0)
      shot(title)
      tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)
    }

    tabButton(tabs, "Главная")
    tapIfExists(app.buttons["header.profile"])
    Thread.sleep(forTimeInterval: 0.8)
    shot("15-Profile")
    app.swipeUp()
    Thread.sleep(forTimeInterval: 0.5)
    shot("15b-Profile-Lower")
    tapIfExists(app.buttons["profile.legal"])
    Thread.sleep(forTimeInterval: 0.6)
    shot("15c-Legal")
    tapIfExists(app.buttons["legal.privacy"])
    Thread.sleep(forTimeInterval: 0.6)
    shot("15d-Privacy")
    tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)
    tapIfExists(app.navigationBars.buttons.firstMatch, timeout: 2)
    tapIfExists(app.buttons["profile.security"])
    Thread.sleep(forTimeInterval: 0.6)
    shot("16-Security")
    let toggle = app.switches["security.pin"].firstMatch
    if toggle.waitForExistence(timeout: 3) {
      toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
      _ = app.buttons["2"].firstMatch.waitForExistence(timeout: 4)
      shot("16b-PIN-Setup")
      for digit in [2, 5, 8, 0, 2, 5, 8, 0] {
        tapIfExists(app.buttons["\(digit)"].firstMatch, timeout: 2)
        Thread.sleep(forTimeInterval: 0.15)
      }
      Thread.sleep(forTimeInterval: 0.8)
      app.terminate()
      app.launch()
      Thread.sleep(forTimeInterval: 3.2)
      shot("17-Lock")
      for digit in [2, 5, 8] { tapIfExists(app.buttons["\(digit)"].firstMatch, timeout: 2) }
      shot("18-Lock-Entering")
    }
  }
}
