//
//  RatesStore.swift
//  KNFinance
//
//  Курсы валют: загрузка из открытого источника, кэш и история для мини-графиков.
//

import Foundation
import Observation

struct CurrencyRate: Identifiable, Hashable {
  let code: String
  let name: String
  /// Сколько сомони за 1 единицу валюты (банк покупает / продаёт).
  let buy: Decimal
  let sell: Decimal
  var id: String { code }

  static let spread = Decimal(6) / 1000

  init(code: String, name: String, mid: Double) {
    self.code = code
    self.name = name
    let middle = Self.rounded(Decimal(mid), 8)
    buy = Self.rounded(middle * (1 - Self.spread), 8)
    sell = Self.rounded(middle * (1 + Self.spread), 8)
  }

  /// Банковское округление до нужного числа знаков.
  static func rounded(_ value: Decimal, _ scale: Int) -> Decimal {
    var source = value
    var result = Decimal()
    NSDecimalRound(&result, &source, scale, .bankers)
    return result
  }

  static let tjs = CurrencyRate(code: "TJS", name: "Сомони", unit: 1)
  private init(code: String, name: String, unit: Decimal) {
    self.code = code
    self.name = name
    buy = unit
    sell = unit
  }

  static let names: [(code: String, name: String)] = [
    ("USD", "Доллар США"), ("EUR", "Евро"), ("RUB", "Российский рубль"), ("CNY", "Китайский юань"),
  ]

  /// Резервные курсы на случай, если сети нет и кэша ещё нет.
  static let fallback: [String: Double] = ["USD": 10.95, "EUR": 11.90, "RUB": 0.118, "CNY": 1.52]

  /// Конвертация через сомони: банк покупает исходную валюту и продаёт целевую.
  static func convert(_ amount: Decimal, from: CurrencyRate, to: CurrencyRate) -> Decimal {
    guard from.code != to.code else { return amount }
    return rounded(amount * from.buy / to.sell, 2)
  }
}

@MainActor @Observable final class RatesStore {
  enum Source: Equatable { case live, cached, fallback }

  private(set) var mids: [String: Double]
  private(set) var history: [String: [Double]]
  private(set) var updatedAt: Date?
  private(set) var source: Source
  private(set) var loading = false
  private let defaults: UserDefaults
  private let session: URLSession
  static let shared = RatesStore()
  static let endpoint = URL(string: "https://open.er-api.com/v6/latest/TJS")!
  /// Источник курсов: условия открытого API требуют ссылку рядом с курсами.
  static let sourcePage = URL(string: "https://www.exchangerate-api.com")!
  /// Как часто обновлять курсы, пока экран открыт. Источник просит не чаще раза в час.
  static let refreshInterval: TimeInterval = 60 * 60

  init(defaults: UserDefaults = .standard, session: URLSession = .shared) {
    self.defaults = defaults
    self.session = session
    if let data = defaults.data(forKey: "rates.cache"),
      let cache = try? JSONDecoder().decode(Cache.self, from: data)
    {
      mids = cache.mids
      history = cache.history
      updatedAt = cache.updatedAt
      source = .cached
    } else {
      mids = CurrencyRate.fallback
      history = [:]
      updatedAt = nil
      source = .fallback
    }
  }

  var rates: [CurrencyRate] {
    CurrencyRate.names.compactMap { item in
      mids[item.code].map { CurrencyRate(code: item.code, name: item.name, mid: $0) }
    }
  }

  var isStale: Bool {
    guard let updatedAt else { return true }
    return Date.now.timeIntervalSince(updatedAt) > Self.refreshInterval
  }

  /// Ответ open.er-api.com: сколько единиц валюты за 1 сомони. Переводим в «сомони за 1 единицу».
  static func parse(_ data: Data) throws -> [String: Double] {
    struct Response: Decodable {
      let result: String
      let rates: [String: Double]
    }
    let response = try JSONDecoder().decode(Response.self, from: data)
    guard response.result == "success" else { throw URLError(.badServerResponse) }
    var mids: [String: Double] = [:]
    for code in ["USD", "EUR", "RUB", "CNY"] {
      if let perSomoni = response.rates[code], perSomoni > 0 { mids[code] = 1 / perSomoni }
    }
    guard !mids.isEmpty else { throw URLError(.cannotParseResponse) }
    return mids
  }

  func refresh(force: Bool = false) async {
    guard !loading, force || isStale else { return }
    loading = true
    defer { loading = false }
    do {
      var request = URLRequest(url: Self.endpoint)
      request.cachePolicy = .reloadIgnoringLocalCacheData
      request.timeoutInterval = 12
      request.httpShouldHandleCookies = false
      let (data, response) = try await session.data(for: request)
      guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
      apply(try Self.parse(data), at: .now)
    } catch {
      if source == .live { source = .cached }
    }
  }

  func apply(_ fresh: [String: Double], at date: Date) {
    for (code, value) in fresh {
      var points = history[code] ?? []
      if points.last != value { points.append(value) }
      history[code] = Array(points.suffix(30))
    }
    mids.merge(fresh) { $1 }
    updatedAt = date
    source = .live
    let cache = Cache(mids: mids, history: history, updatedAt: date)
    if let data = try? JSONEncoder().encode(cache) { defaults.set(data, forKey: "rates.cache") }
  }

  private struct Cache: Codable {
    let mids: [String: Double]
    let history: [String: [Double]]
    let updatedAt: Date
  }
}
