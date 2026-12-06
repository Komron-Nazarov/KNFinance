//
//  RecoveryTests.swift
//  KNFinanceTests
//
//  Created by Komron Nazarov on 02/12/26.
//

import Foundation
import Testing

@testable import KNFinance

private final class LostReply: URLProtocol, @unchecked Sendable {
  static let lock = NSLock()
  nonisolated(unsafe) static var requests: [Data] = []
  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    if request.url?.lastPathComponent == "history" {
      reply(
        Data(
          #"[{"id":"seed","sender":"cash","recipient":"komron","amount":248000,"title":"Пополнение","date":"2026-11-25T08:10:00Z"}]"#
            .utf8))
      return
    }
    var body = request.httpBody
    if body == nil, let stream = request.httpBodyStream {
      stream.open()
      defer { stream.close() }
      var buffer = [UInt8](repeating: 0, count: 512)
      var data = Data()
      while true {
        let count = stream.read(&buffer, maxLength: buffer.count)
        if count <= 0 { break }
        data.append(contentsOf: buffer.prefix(count))
      }
      body = data
    }
    guard let data = body,
      var op = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    else {
      client?.urlProtocol(self, didFailWithError: URLError(.badURL))
      return
    }
    Self.lock.lock()
    Self.requests.append(data)
    let lost = Self.requests.count == 1
    Self.lock.unlock()
    if lost {
      client?.urlProtocol(self, didFailWithError: URLError(.networkConnectionLost))
      return
    }
    op["date"] = "2026-12-01T08:10:00Z"
    op["title"] = "Перевод"
    reply(try! JSONSerialization.data(withJSONObject: op))
  }
  private func reply(_ data: Data) {
    client?.urlProtocol(
      self,
      didReceive: HTTPURLResponse(
        url: request.url!, statusCode: 200, httpVersion: nil, headerFields: nil)!,
      cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: data)
    client?.urlProtocolDidFinishLoading(self)
  }
  override func stopLoading() {}
}

@MainActor struct RecoveryTests {
  @Test func relaunchReplaysOriginalConfirmation() async throws {
    let name = UUID().uuidString
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [LostReply.self]
    let session = URLSession(configuration: config)
    LostReply.lock.withLock { LostReply.requests = [] }
    let first = Bank(defaults: defaults, session: session)
    first.configure(profile: .komron, remote: true, address: "http://demo.test")
    await first.refresh()
    do {
      _ = try await first.submit(amount: 12000, recipient: .somon)
      Issue.record("Ответ должен потеряться")
    } catch { #expect(first.pending != nil && first.feedback == 0) }
    let restored = Bank(defaults: defaults, session: session)
    #expect(restored.pending == first.pending)
    await restored.refresh()
    #expect(restored.recovered?.id == first.pending?.body.id)
    #expect(restored.feedback == 1 && restored.pending == nil)
    let requests = LostReply.lock.withLock { LostReply.requests }
    #expect(
      try requests.map { try JSONDecoder().decode(RequestBody.self, from: $0) } == [
        first.pending!.body, first.pending!.body,
      ])
  }
}
