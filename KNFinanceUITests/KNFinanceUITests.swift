//
//  KNFinanceUITests.swift
//  KNFinanceUITests
//
//  Created by Komron Nazarov on 29/11/26.
//

import XCTest

@MainActor final class KNFinanceUITests: XCTestCase {
  override func setUpWithError() throws { continueAfterFailure = false }

  func testLockAndScroll() throws {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    let card = app.descendants(matching: .any)["cardCarousel"].firstMatch
    card.tap()
    app.buttons["Заблокировать карту"].tap()
    XCTAssertTrue(app.buttons["Разблокировать карту"].exists)
    app.navigationBars["Карта"].buttons.firstMatch.tap()
    XCTAssertTrue(app.buttons["transfer"].isEnabled)
    let balance = app.staticTexts["balance"]
    let before = balance.frame.minY
    let cardBefore = card.frame.minY
    let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.72, dy: 0.12))
    card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.8)).press(
      forDuration: 0.03, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
    XCTAssertEqual(balance.frame.minY, before, accuracy: 1)
    XCTAssertTrue(
      app.descendants(matching: .any)["bankNavigation"].firstMatch.buttons["Главная"].isSelected)
    if ProcessInfo.processInfo.environment["KN_LARGE_TEST"] == "1" {
      app.buttons["transfer"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        .press(forDuration: 0.03, thenDragTo: end, withVelocity: .fast, thenHoldForDuration: 0)
      XCTAssertLessThan(card.frame.minY, cardBefore - 10)
    }
    app.terminate()
    app.launch()
    XCTAssertTrue(card.label.contains("заблокирована"))
  }
  func testCardCarouselAndTheme() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch
    let carousel = app.descendants(matching: .any)["cardCarousel"].firstMatch
    XCTAssertTrue(carousel.label.contains("Электронная"))
    XCTAssertTrue(app.staticTexts["cardBalance"].label.contains("496,00"))
    capture("Home-Wallet")
    capture("Backdrop-Wallet", screenshot: carousel.screenshot())
    carousel.swipeLeft()
    XCTAssertTrue(carousel.label.contains("Основная"))
    XCTAssertTrue(app.staticTexts["cardBalance"].label.contains("364,00"))
    capture("Home-Physical")
    capture("Backdrop-Physical", screenshot: carousel.screenshot())
    carousel.tap()
    app.buttons["Перевернуть карту"].tap()
    XCTAssertTrue(carousel.label.contains("Оборот карты"))
    carousel.tap()
    XCTAssertTrue(app.buttons["Перевернуть карту"].exists)
    app.buttons["Заблокировать карту"].tap()
    XCTAssertTrue(carousel.label.contains("заблокирована"))
    carousel.swipeLeft()
    XCTAssertTrue(carousel.label.contains("Премиум"))
    capture("Backdrop-Premium", screenshot: carousel.screenshot())
    XCTAssertTrue(app.buttons["Заблокировать карту"].exists)
    carousel.swipeLeft()
    XCTAssertTrue(carousel.label.contains("Электронная"))
    carousel.swipeRight()
    XCTAssertTrue(carousel.label.contains("Премиум"))
    app.navigationBars["Карта"].buttons.firstMatch.tap()
    XCTAssertTrue(carousel.label.contains("Премиум"))
    capture("Home-Premium")
    tabs.buttons["Главная"].tap()
    app.buttons["header.profile"].tap()
    app.buttons["profile.appearance"].tap()
    for mode in ["Светлая", "Тёмная"] {
      app.buttons[mode].tap()
      XCTAssertTrue(app.buttons[mode].isSelected)
    }
    app.terminate()
    app.launch()
    tabs.buttons["Главная"].tap()
    app.buttons["header.profile"].tap()
    app.buttons["profile.appearance"].tap()
    XCTAssertTrue(app.buttons["Тёмная"].isSelected)
    app.buttons["Системная"].tap()
  }

  func testConsentAndErase() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launchEnvironment["KN_UI_CONSENT"] = "1"
    app.launch()
    let proceed = app.buttons["Продолжить"]
    func accept() {
      XCTAssertTrue(proceed.waitForExistence(timeout: 8))
      XCTAssertFalse(proceed.isEnabled)
      for name in ["consent.terms", "consent.age"] {
        app.switches[name].firstMatch.coordinate(withNormalizedOffset: CGVector(dx: 0.94, dy: 0.5)).tap()
      }
      XCTAssertTrue(proceed.isEnabled)
      proceed.tap()
      XCTAssertTrue(proceed.waitForNonExistence(timeout: 4))
    }
    accept()
    app.buttons["home.eye"].tap()
    app.buttons["header.profile"].tap()
    app.buttons["profile.legal"].tap()
    app.buttons["legal.privacy"].tap()
    XCTAssertTrue(app.staticTexts["Что хранится на устройстве"].waitForExistence(timeout: 3))
    app.navigationBars.buttons.firstMatch.tap()
    app.buttons["legal.erase"].tap()
    app.alerts.buttons["Удалить"].tap()
    accept()
    XCTAssertNotEqual(app.staticTexts["balance"].label, "••••••")
  }

  func testThemeSliderOnHome() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    let slider = app.descendants(matching: .any)["home.theme"].firstMatch
    XCTAssertTrue(slider.waitForExistence(timeout: 6))
    let before = slider.value as? String
    slider.tap()
    XCTAssertNotEqual(slider.value as? String, before)
    slider.tap()
    XCTAssertEqual(slider.value as? String, before)
  }

  func testHomeGoalPrivacyAndReceiving() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    app.buttons["home.eye"].tap()
    XCTAssertEqual(app.staticTexts["balance"].label, "••••••")
    XCTAssertEqual(app.staticTexts["cardBalance"].label, "••••••")
    app.buttons["home.goal"].tap()
    app.textFields["Например, на поездку"].tap()
    app.textFields["Например, на поездку"].typeText("Отпуск")
    app.textFields["Целевая сумма"].tap()
    app.textFields["Целевая сумма"].typeText("3000")
    app.textFields["Уже накоплено"].tap()
    app.textFields["Уже накоплено"].typeText("600")
    app.buttons["Сохранить"].tap()
    app.terminate()
    app.launch()
    XCTAssertEqual(app.staticTexts["balance"].label, "••••••")
    app.buttons["home.eye"].tap()
    XCTAssertTrue(app.staticTexts["balance"].label.contains("480,00"))
    XCTAssertTrue(app.buttons["home.goal"].label.contains("Отпуск"))
    app.buttons["Получить"].tap()
    XCTAssertTrue(app.navigationBars["Мой QR"].exists)
  }

  private func capture(_ name: String, screenshot: XCUIScreenshot? = nil) {
    let image = XCTAttachment(screenshot: screenshot ?? XCUIScreen.main.screenshot())
    image.name = name
    image.lifetime = .keepAlways
    add(image)
  }

  func testDragAcrossScannerToHistory() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch
    let middle = CGVector(dx: 0.5, dy: 0.5)
    tabs.buttons["Главная"].coordinate(withNormalizedOffset: middle).press(forDuration: 0.12,
      thenDragTo: tabs.buttons["История"].coordinate(withNormalizedOffset: middle))
    XCTAssertTrue(app.navigationBars["История"].waitForExistence(timeout: 4), app.debugDescription)
    XCTAssertTrue(tabs.buttons["История"].isSelected)
  }

  func testTabNavigation() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    let tabs = app.descendants(matching: .any)["bankNavigation"].firstMatch
    tabs.buttons["История"].tap()
    XCTAssertTrue(app.navigationBars["История"].waitForExistence(timeout: 4))
    capture("KN-History")
    app.buttons["Входящие"].tap()
    XCTAssertTrue(app.buttons["Входящие"].isSelected)
    tabs.buttons["Главная"].tap()
    app.buttons["header.profile"].tap()
    capture("KN-Profile")
    app.buttons["profile.security"].tap()
    XCTAssertTrue(app.navigationBars["Безопасность"].waitForExistence(timeout: 4))
    // На профиле и вложенных страницах нижней панели нет.
    XCTAssertTrue(tabs.waitForNonExistence(timeout: 4))
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertFalse(tabs.exists)
    app.navigationBars["Профиль"].buttons["Назад"].tap()
    XCTAssertTrue(tabs.waitForExistence(timeout: 4))
    tabs.buttons["Платежи"].tap()
    XCTAssertTrue(app.navigationBars["Платежи"].exists)
    capture("KN-Transfers")
    app.buttons["Новый перевод"].tap()
    XCTAssertTrue(app.buttons["Продолжить"].exists)
    app.buttons["Закрыть"].tap()
    tabs.buttons["Главная"].tap()
    app.buttons["header.profile"].tap()
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Демо-настройки'")).firstMatch.tap()
    XCTAssertTrue(app.buttons["Сохранить"].exists)
    app.buttons["Закрыть"].tap()
    app.navigationBars["Профиль"].buttons["Назад"].tap()
    XCTAssertTrue(app.buttons["transfer"].exists)
  }

  func testReceiveQRAndHelp() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    app.descendants(matching: .any)["bankNavigation"].firstMatch.buttons["Ещё"].tap()
    capture("KN-Services")
    app.buttons["Мой QR"].tap()
    let amount = app.textFields["Сумма по желанию"]
    amount.tap()
    amount.typeText("12,50")
    XCTAssertTrue(app.images["QR-код для получения перевода"].exists)
    XCTAssertTrue(app.buttons["Поделиться кодом"].exists)
    app.navigationBars.buttons.element(boundBy: 0).tap()
    app.buttons["Помощь"].tap()
    app.buttons["Как получить перевод по QR?"].tap()
    XCTAssertTrue(
      app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Откройте'")).firstMatch.exists
    )
  }

  func testSearchProfilePreferencesAndQRPayment() {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    app.launch()
    app.buttons["header.search"].tap()
    let search = app.textFields["operationSearch"]
    XCTAssertTrue(search.waitForExistence(timeout: 4))
    search.tap()
    search.typeText("48000000")
    XCTAssertTrue(app.staticTexts["Операций по фильтру не найдено"].exists)
    app.buttons["Очистить поиск"].tap()
    XCTAssertTrue(app.staticTexts["Недавние операции"].exists)
    app.navigationBars["Поиск операций"].buttons.firstMatch.tap()
    app.buttons["header.profile"].tap()
    app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Параметры главной'")).firstMatch.tap()
    XCTAssertTrue(
      app.navigationBars["Параметры главной"].waitForExistence(timeout: 4), app.debugDescription)
    app.buttons["1"].tap()
    app.buttons["3"].tap()
    app.navigationBars.buttons.element(boundBy: 0).tap()
    app.navigationBars["Профиль"].buttons["Назад"].tap()
    XCTAssertTrue(app.buttons["nav.scan"].waitForExistence(timeout: 4))
    app.buttons["nav.scan"].tap()
    app.buttons["Считать демо-код"].tap()
    let next = app.buttons["Продолжить"]
    XCTAssertTrue(next.waitForExistence(timeout: 12), app.debugDescription)
    XCTAssertEqual(app.textFields["Сумма в сомони"].value as? String, "120,00")
    next.tap()
    app.buttons["Подтвердить"].tap()
    XCTAssertTrue(app.staticTexts["Демо-квитанция KNFinance"].waitForExistence(timeout: 5))
    app.buttons["Закрыть"].tap()
    XCTAssertTrue(app.staticTexts["balance"].label.contains("360,00"))
  }
  func testScannerReturnsToCurrentPage() {
    let app = XCUIApplication()
    app.launch()
    let nav = app.descendants(matching: .any)["bankNavigation"].firstMatch
    nav.buttons["Ещё"].tap()
    app.buttons["Помощь"].tap()
    XCTAssertTrue(nav.waitForNonExistence(timeout: 4))
    app.navigationBars.buttons.element(boundBy: 0).tap()
    XCTAssertTrue(nav.waitForExistence(timeout: 4))
    nav.buttons["nav.scan"].tap()
    XCTAssertTrue(app.navigationBars["QR-сканер"].waitForExistence(timeout: 4))
    app.buttons["Закрыть"].tap()
    XCTAssertTrue(app.navigationBars["Ещё"].waitForExistence(timeout: 4))
    XCTAssertTrue(nav.buttons["Ещё"].isSelected)
  }

  func testLocalTransfer() throws { try transfer(live: false) }

  // The dedicated test Compose project must start with its own fresh seed.
  func testLiveSender() throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["KN_LIVE_TEST"] == "1")
    try transfer(live: true)
  }
  func testLiveRecipient() throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["KN_LIVE_TEST"] == "1")
    let app = XCUIApplication()
    app.launchArguments = [
      "-bank.remote", "YES", "-bank.profile", "somon", "-bank.address", "http://127.0.0.1:18766",
    ]
    app.launch()
    let incoming = app.buttons.matching(NSPredicate(format: "label CONTAINS '+120,00'")).firstMatch
    XCTAssertTrue(incoming.waitForExistence(timeout: 12))
    incoming.tap()
    XCTAssertTrue(
      app.staticTexts["Демо-квитанция KNFinance"].waitForExistence(timeout: 5), app.debugDescription
    )
  }
  private func transfer(live: Bool) throws {
    let app = XCUIApplication()
    app.launchEnvironment["KN_UI_SUITE"] = "test." + UUID().uuidString
    if live {
      app.launchArguments = [
        "-bank.remote", "YES", "-bank.address", "http://127.0.0.1:18766", "-bank.profile", "komron",
      ]
    }
    app.launch()
    let balance = app.staticTexts["balance"]
    XCTAssertTrue(balance.waitForExistence(timeout: 10))
    let funded = NSPredicate(format: "label CONTAINS '480,00'")
    expectation(for: funded, evaluatedWith: balance)
    waitForExpectations(timeout: 12)
    let card = app.descendants(matching: .any)["cardCarousel"].firstMatch
    card.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
      forDuration: 0.15,
      thenDragTo: card.coordinate(withNormalizedOffset: CGVector(dx: 0.83, dy: 0.55)))
    let send = app.buttons["transfer"]
    if !send.isHittable { app.swipeUp() }
    send.tap()
    app.buttons["recipient"].tap()
    app.buttons["Сомон"].tap()
    let input = app.textFields["Сумма в сомони"]
    input.tap()
    input.typeText("120")
    let projection = app.staticTexts["projection"]
    XCTAssertTrue(projection.label.contains("360,00"))
    let next = app.buttons["Продолжить"]
    if !next.isHittable { app.swipeUp() }
    next.tap()
    app.buttons["Подтвердить"].tap()
    XCTAssertTrue(app.staticTexts["Демо-квитанция KNFinance"].waitForExistence(timeout: 12))
    app.buttons["Закрыть"].tap()
    XCTAssertTrue(balance.label.contains("360,00"))
    let allOperations = app.buttons["Все операции"]
    let dock = app.descendants(matching: .any)["bankNavigation"].firstMatch
    if !allOperations.isHittable || allOperations.frame.maxY >= dock.frame.minY {
      let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.20, dy: 0.82))
      let end = app.coordinate(withNormalizedOffset: CGVector(dx: 0.20, dy: 0.42))
      start.press(forDuration: 0.05, thenDragTo: end)
    }
    XCTAssertTrue(allOperations.isHittable && allOperations.frame.maxY < dock.frame.minY,
                  app.debugDescription)
    allOperations.tap()
    XCTAssertTrue(app.navigationBars["История"].waitForExistence(timeout: 4), app.debugDescription)
    let outgoing = app.buttons.matching(NSPredicate(format: "label CONTAINS '120,00'")).firstMatch
    outgoing.tap()
    XCTAssertTrue(
      app.staticTexts["Демо-квитанция KNFinance"].waitForExistence(timeout: 5), app.debugDescription
    )
  }
}
