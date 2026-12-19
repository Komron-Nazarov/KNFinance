# KN Finance

Мобильный банк для iOS на SwiftUI: счета, карты, переводы, платежи, аналитика и безопасность уровня реальных банковских приложений.

![Swift 6](https://img.shields.io/badge/Swift-6-orange) ![iOS 27.2+](https://img.shields.io/badge/iOS-27.2%2B-blue) ![CI](https://github.com/Komron-Nazarov/KNFinance/actions/workflows/ci.yml/badge.svg)

## Возможности

| Раздел | Что умеет |
| --- | --- |
| **Вход и безопасность** | Онбординг, вход по номеру телефона с кодом из SMS, PIN-код (солёный SHA-256 в Keychain, 5 попыток), Face ID / Touch ID / Optic ID, автоблокировка, заслонка в переключателе приложений, режим скрытия балансов |
| **Главная** | Общий баланс во всех валютах, быстрые действия, карусель карт, счета, цели, быстрые переводы избранным, траты месяца, курсы валют |
| **Карты** | Реквизиты и CVV после биометрии, переворот карты, блокировка/разблокировка, лимиты, бесконтактная/онлайн/зарубежная оплата, дизайн карты, выпуск виртуальной карты |
| **Переводы** | По номеру телефона, на карту любого банка (проверка Луна), между своими счетами, обмен валют, комиссии и лимиты, подтверждение и квитанция с «Поделиться» |
| **Платежи** | Каталог услуг (связь, интернет, ЖКХ, налоги, образование, госуслуги), поиск, шаблоны, оплата по QR-коду (VisionKit) |
| **История** | Поиск, фильтры по типу, категории и счёту, группировка по дням, детали операции, повтор перевода, оспаривание |
| **Аналитика** | Swift Charts: траты по категориям с выбором сектора, доходы и расходы по месяцам, советы |
| **Ещё** | Цели-копилки, курсы и конвертер, уведомления, профиль, настройки темы, чат поддержки |

## Технологии

- **Swift 6** (строгая проверка конкурентности), изоляция `MainActor` по умолчанию, `nonisolated` модели
- **SwiftUI** с дизайном **Liquid Glass** (`glassEffect`, `GlassEffectContainer`, `.glass` кнопки), новый `Tab` API, `tabBarMinimizeBehavior`
- **Observation** (`@Observable`) вместо `ObservableObject`
- **Swift Charts**, **VisionKit** (`DataScannerViewController`), **LocalAuthentication**, **CryptoKit**, **Security** (Keychain)
- **Swift Testing** для модульных тестов, **XCTest** для UI-тестов
- **GitHub Actions** на образе `xcode-27`

## Архитектура

```
KNFinance/
├── App/                 # точка входа, контейнер зависимостей, роутер, корневой экран
├── Core/
│   ├── Models/          # Money, Account, Card, Transaction, …  (nonisolated, Sendable)
│   ├── Services/        # BankStore, SessionManager, PIN/Keychain/Biometric, API + mock
│   └── Utilities/       # форматтеры, валидаторы, конвертер валют
├── DesignSystem/        # Theme и переиспользуемые компоненты
└── Features/            # экраны по разделам: Home, Cards, Transfers, Payments, …
```

- `BankServicing` — контракт API банка. Сейчас используется `MockBankService` с детерминированными демо-данными; для продакшена достаточно реализовать сетевой клиент с тем же протоколом.
- `BankStore` — единый источник правды: загрузка данных, валидация, комиссии, лимиты и выполнение операций.
- `SessionManager` — сценарий входа: онбординг → SMS → PIN → блокировка/разблокировка.
- `AppRouter` — вкладки, навигационные стеки и модальные сценарии.

## Запуск

1. Xcode 27.2 или новее.
2. Откройте `KNFinance.xcodeproj` и запустите схему **KNFinance**.
3. Демо-вход: любой таджикский номер (например, `93 123 45 67`), код из SMS — `123456`.

Тесты: `⌘U` в Xcode или

```bash
xcodebuild test -project KNFinance.xcodeproj -scheme KNFinance \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2'
```

## Что нужно для выхода в продакшен

- Реальный бэкенд (OAuth 2.0 / mTLS, certificate pinning) вместо `MockBankService`
- Push-уведомления (APNs) и Apple Pay / Wallet provisioning (требуют entitlement от Apple)
- Локализация на таджикский и английский в `Localizable.xcstrings`
- Аудит безопасности и соответствие требованиям Национального банка Таджикистана
