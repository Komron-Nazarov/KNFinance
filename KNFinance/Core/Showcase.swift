//
//  Showcase.swift
//  KNFinance
//
//  Демо-данные для показа: три месяца правдоподобной истории для обоих профилей.
//  Генерация детерминированная и привязана к текущей дате, поэтому
//  аналитика, прогноз и «сегодня» всегда выглядят живыми.
//

import Foundation

enum Showcase {
  /// Простой детерминированный генератор, чтобы демо выглядело одинаково при каждом запуске.
  private struct Random {
    var state: UInt64
    mutating func next() -> UInt64 {
      state = state &* 6364136223846793005 &+ 1442695040888963407
      return state >> 33
    }
    mutating func int(_ range: ClosedRange<Int>) -> Int {
      range.lowerBound + Int(next() % UInt64(range.count))
    }
    mutating func chance(_ p: Double) -> Bool { Double(next() % 10_000) / 10_000 < p }
    mutating func pick<T>(_ items: [T]) -> T { items[int(0...(items.count - 1))] }
  }

  private static let shops: [(String, ClosedRange<Int>)] = [
    ("Супермаркет «Пайкар»", 4_500...38_000),
    ("Кофейня Lumen", 1_800...4_800),
    ("Такси", 1_500...6_500),
    ("Кафе «Рохат»", 6_000...22_000),
    ("Аптека «Шифо»", 2_500...14_000),
    ("Книжный магазин", 5_000...18_000),
    ("Кинотеатр «Ватан»", 4_000...9_000),
    ("Фитнес-клуб Pulse", 25_000...25_000),
    ("Ресторан «Сафо»", 18_000...60_000),
        ("Цветы «Гулнор»", 8_000...25_000),
    ("Заправка", 15_000...42_000),
    ("Рынок «Корвон»", 6_000...30_000),
    ("Пекарня «Нон»", 800...3_500),
  ]

  private static let friends: [(name: String, phone: String)] = [
    ("Фаррух Каримов", "+992 90 412 33 18"),
    ("Мадина Рахимова", "+992 93 507 21 44"),
    ("Шахзод Назаров", "+992 98 260 15 70"),
    ("Нилуфар Саидова", "+992 92 731 09 52"),
  ]

  static func operations(now: Date = .now, days: Int = 92, calendar: Calendar = .current) -> [Operation] {
    var rng = Random(state: 20_261_219)
    var ops: [Operation] = []
    let iso = ISO8601DateFormatter()
    let today = calendar.startOfDay(for: now)
    var counter = 0

    func add(_ day: Date, hour: Int, minute: Int, sender: String, recipient: String, amount: Int,
             title: String, detail: String? = nil, card: CardKind? = nil) {
      guard let date = calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day), date <= now
      else { return }
      counter += 1
      ops.append(Operation(id: String(format: "demo-%04d", counter), sender: sender, recipient: recipient,
                           amount: Int64(amount), title: title, date: iso.string(from: date),
                           detail: detail, card: card?.rawValue))
    }

    // Стартовые остатки до начала периода.
    if let first = calendar.date(byAdding: .day, value: -days - 1, to: today) {
      add(first, hour: 9, minute: 0, sender: "cash", recipient: "komron", amount: 1_500_000, title: "Пополнение счёта")
      add(first, hour: 9, minute: 30, sender: "cash", recipient: "somon", amount: 800_000, title: "Пополнение счёта")
    }

    for offset in stride(from: days, through: 0, by: -1) {
      guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { continue }
      let dayOfMonth = calendar.component(.day, from: day)
      let weekday = calendar.component(.weekday, from: day)
      let weekend = weekday == 1 || weekday == 7

      // Доходы.
      if dayOfMonth == 1 {
        add(day, hour: 8, minute: 30, sender: "cash", recipient: "komron", amount: 250_000, title: "Пополнение карты",
            card: .wallet)
        add(day, hour: 8, minute: 45, sender: "cash", recipient: "somon", amount: 200_000, title: "Пополнение карты",
            card: .wallet)
      }
      if dayOfMonth == 5 {
        add(day, hour: 10, minute: 15, sender: "employer", recipient: "komron", amount: 840_000, title: "Зарплата",
            card: .physical)
        add(day, hour: 11, minute: 5, sender: "employer", recipient: "somon", amount: 520_000, title: "Зарплата",
            card: .physical)
      }
      if dayOfMonth == 20 {
        add(day, hour: 16, minute: 40, sender: "freelance", recipient: "komron", amount: rng.int(150_000...320_000),
            title: "Оплата проекта", card: .premium)
      }

      // Регулярные платежи.
      if dayOfMonth == 7 {
        add(day, hour: 9, minute: 20, sender: "komron", recipient: "pay.power", amount: rng.int(18_000...32_000),
            title: "Электроэнергия", detail: "Л/с 1204 5567", card: .physical)
        add(day, hour: 9, minute: 24, sender: "komron", recipient: "pay.water", amount: rng.int(6_000...9_000),
            title: "Водоснабжение", detail: "Л/с 3380 1122", card: .physical)
      }
      if dayOfMonth == 10 {
        add(day, hour: 20, minute: 10, sender: "komron", recipient: "pay.home-net", amount: 22_000,
            title: "Домашний интернет", detail: "Договор 77 1043", card: .wallet)
        add(day, hour: 20, minute: 12, sender: "komron", recipient: "pay.tv", amount: 9_000,
            title: "Цифровое ТВ", detail: "Абонент 55 210", card: .wallet)
        add(day, hour: 19, minute: 5, sender: "somon", recipient: "pay.fiber", amount: 18_000,
            title: "Оптоволокно", detail: "Договор 61 2210", card: .wallet)
      }
      if dayOfMonth == 15 {
        add(day, hour: 12, minute: 0, sender: "komron", recipient: "pay.gas", amount: rng.int(5_000...14_000),
            title: "Газ", detail: "Л/с 9031 7744", card: .physical)
      }
      if dayOfMonth == 25 && rng.chance(0.6) {
        add(day, hour: 14, minute: 30, sender: "komron", recipient: "pay.fines", amount: 10_000,
            title: "Штрафы ГАИ", detail: "Пост. 0457", card: .physical)
      }
      if weekday == 2 {
        add(day, hour: 8, minute: rng.int(0...50), sender: "komron", recipient: "pay.tcell", amount: rng.pick([3_000, 5_000, 10_000]),
            title: "Tcell", detail: "+992 92 777 14 40", card: .wallet)
        add(day, hour: 9, minute: rng.int(0...50), sender: "somon", recipient: "pay.megafon", amount: rng.pick([3_000, 5_000]),
            title: "MegaFon", detail: "+992 90 600 22 18", card: .wallet)
      }

      // Повседневные покупки.
      let purchases = weekend ? rng.int(1...3) : rng.int(0...2)
      for index in 0..<purchases {
        let shop = rng.pick(shops)
        let card: CardKind = rng.chance(0.25) ? .premium : (rng.chance(0.25) ? .wallet : .physical)
        add(day, hour: 9 + index * 4 + rng.int(0...3), minute: rng.int(0...59), sender: "komron", recipient: "shop",
            amount: rng.int(shop.1), title: shop.0, card: card)
      }
      if rng.chance(0.03) {
        add(day, hour: 18, minute: rng.int(0...59), sender: "komron", recipient: "shop",
            amount: rng.int(30_000...180_000), title: "Магазин электроники", card: .premium)
      }
      for index in 0..<(weekend ? rng.int(0...2) : rng.int(0...1)) {
        let shop = rng.pick(shops)
        add(day, hour: 10 + index * 5 + rng.int(0...3), minute: rng.int(0...59), sender: "somon", recipient: "shop",
            amount: rng.int(shop.1), title: shop.0, card: rng.chance(0.7) ? .physical : .wallet)
      }
      if rng.chance(0.05) {
        add(day, hour: 15, minute: rng.int(0...59), sender: "shop", recipient: "komron", amount: rng.int(3_000...25_000),
            title: "Возврат покупки")
      }

      // Переводы.
      if rng.chance(0.22) {
        let komronSends = rng.chance(0.6)
        add(day, hour: rng.int(11...21), minute: rng.int(0...59),
            sender: komronSends ? "komron" : "somon", recipient: komronSends ? "somon" : "komron",
            amount: rng.pick([5_000, 10_000, 15_000, 20_000, 30_000, 50_000]), title: "Перевод")
      }
      if rng.chance(0.12) {
        let friend = rng.pick(friends)
        let digits = friend.phone.filter(\.isNumber)
        add(day, hour: rng.int(12...22), minute: rng.int(0...59), sender: "komron", recipient: "phone:" + digits,
            amount: rng.pick([10_000, 20_000, 25_000, 40_000, 60_000]), title: friend.name, detail: friend.phone,
            card: .physical)
      }
    }
    return ops.sorted { $0.date > $1.date }
  }
}
