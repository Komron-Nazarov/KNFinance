//
//  HistoryStateTests.swift
//  KNFinanceTests
//
//  Пустая история и отсутствие связи не должны выглядеть одинаково.
//

import Foundation
import Testing

@testable import KNFinance

private final class NoConnection: URLProtocol, @unchecked Sendable {
  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
  }
  override func stopLoading() {}
}

@MainActor struct HistoryStateTests {
  @Test func serverModeLoadsThenReportsProblem() async throws {
    let name = "state-\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: name))
    defer { defaults.removePersistentDomain(forName: name) }
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [NoConnection.self]
    let bank = Bank(defaults: defaults, session: URLSession(configuration: configuration))
    #expect(bank.historyState(empty: "Пусто", symbol: "clock") == .empty(symbol: "clock", text: "Пусто"))

    bank.configure(profile: .komron, remote: true, address: "http://demo.test")
    #expect(bank.historyState(empty: "Пусто", symbol: "clock") == .loading)

    await bank.refresh()
    let problem = try #require(bank.problem)
    #expect(bank.historyState(empty: "Пусто", symbol: "clock") == .failed(problem))
  }
}
