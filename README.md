# KNFinance

[![CI](https://github.com/Komron-Nazarov/KNFinance/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Komron-Nazarov/KNFinance/actions/workflows/ci.yml)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-black)
![SwiftUI](https://img.shields.io/badge/SwiftUI-E00024)

Демо мобильного банка для iPhone: карты, переводы, платежи, аналитика и вход по PIN или Face ID. Приложение написано на Swift и SwiftUI без сторонних библиотек. Для показа на двух телефонах есть сервер на Go и PostgreSQL.

Это учебный проект: счета и операции вымышлены, настоящих денег в нём нет.

<p align="center">
  <img src="demo/tabs.png" alt="Экраны переводов, истории и раздела «Ещё»" width="720">
</p>
<p align="center">
  <img src="demo/card-faces.png" alt="Три карты: электронная, основная и премиальная" width="720">
</p>

Видео с работой приложения: [demo/KNFinance.mp4](demo/KNFinance.mp4).

**In English.** A demo mobile banking app for iPhone: cards, transfers, payments, analytics and sign-in with a PIN or Face ID. Built with Swift and SwiftUI, no third-party libraries. A small Go and PostgreSQL server lets two phones send money to each other. All accounts and transactions are fictional.

## Возможности

- **Карты.** Три карты с наклоном и переворотом, блокировка, суточный лимит, показ реквизитов после подтверждения.
- **Переводы.** По клиенту, номеру телефона, QR-коду и между своими картами, с квитанцией.
- **Платежи.** Мобильная связь с определением оператора, интернет, коммунальные и госуслуги, шаблоны.
- **История.** Поиск, фильтр по направлению, график за семь дней и выписка в PDF.
- **Аналитика.** Расходы по категориям и месяцам, прогноз трат до конца месяца.
- **Сервисы.** Курсы валют с конвертером, копилка с округлением, разделение счёта, личный журнал, демо-чат поддержки.
- **Оформление.** Светлая и тёмная темы, крупный шрифт, VoiceOver и «Уменьшение движения».

## Как устроено

| Тема | Решение |
| --- | --- |
| Деньги | Суммы хранятся целыми дирамами в `Int64`, без чисел с плавающей точкой |
| Повтор перевода | У каждой операции свой UUID: повтор после обрыва связи не списывает деньги второй раз |
| Сервер | Счета блокируются в постоянном порядке, перевод проходит в одной транзакции PostgreSQL |
| PIN-код | В Keychain лежит только солёный хеш PBKDF2, паузы после ошибок растут |
| Подтверждение | При включённом PIN переводы, оплата и реквизиты требуют Face ID или PIN-код |
| Приватность | Содержимое закрыто в переключателе приложений, «глаз» скрывает суммы на экранах |

```
KNFinance/
  App/            запуск, навигация, нижняя панель
  Core/           счёт, платежи, безопасность, курсы, выписка
  DesignSystem/   цвета, отступы, общие элементы
  Features/       экраны по разделам
KNFinanceTests/   тесты логики (Swift Testing)
KNFinanceUITests/ сценарии интерфейса и снимки экранов
backend/          сервер на Go и схема PostgreSQL
```

## Запуск

Нужны Xcode 27.2 и симулятор с iOS 17 или новее.

```sh
git clone https://github.com/Komron-Nazarov/KNFinance.git
cd KNFinance
open KNFinance.xcodeproj
```

Выберите схему KNFinance и симулятор iPhone, затем нажмите Run. Сервер не нужен: по умолчанию операции хранятся на устройстве. Чтобы увидеть приложение с историей за три месяца, откройте «Профиль → Демо-настройки → Заполнить демо-данными». Эта кнопка заменяет текущую историю.

Показ на двух устройствах с сервером описан в [docs/DEMO.md](docs/DEMO.md).

## Тесты

```sh
xcodebuild -scheme KNFinance -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -parallel-testing-enabled NO test
docker compose run --build --rm test
```

GitHub Actions на каждый push в `main` и `develop` собирает приложение, запускает тесты логики и проверяет сервер на PostgreSQL с `-race`. Сценарии интерфейса запускаются локально.

## Ограничения

- Демо API рассчитан на доверенную локальную сеть: профиль выбирается в приложении, входа по паролю на сервере нет.
- Оплата услуг, контакты и чат поддержки работают как демонстрация на устройстве.
- Курсы валют загружаются из [открытого источника](https://open.er-api.com) и показаны для примера.

## Автор

Komron Nazarov
