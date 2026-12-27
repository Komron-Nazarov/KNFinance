//
//  Server.swift
//  KNFinance
//
//  Created by Komron Nazarov on 02/12/26.
//

import Foundation

struct RequestBody: Codable, Equatable {
  let id: String
  let sender, recipient: Profile
  let amount: Int64
}
struct PendingTransfer: Codable, Equatable {
  let base: URL
  let body: RequestBody
}

enum DemoAPI {
  static func baseURL(_ address: String) -> URL? {
    guard let c = URLComponents(string: address.trimmingCharacters(in: .whitespacesAndNewlines)),
      ["http", "https"].contains(c.scheme), let host = c.host, !host.isEmpty,
      c.user == nil, c.password == nil, c.query == nil, c.fragment == nil
    else { return nil }
    return c.url
  }
  static func history(base: URL, profile: Profile, session: URLSession) async throws -> [Operation]
  {
    var request = URLRequest(url: base.appendingPathComponent("history"))
    request.setValue(profile.rawValue, forHTTPHeaderField: "X-Demo-Profile")
    return try await fetch(request, session: session)
  }
  static func post(_ pending: PendingTransfer, session: URLSession) async throws -> Operation {
    var request = URLRequest(url: pending.base.appendingPathComponent("transfers"))
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")
    request.setValue(pending.body.sender.rawValue, forHTTPHeaderField: "X-Demo-Profile")
    request.httpBody = try JSONEncoder().encode(pending.body)
    let op: Operation = try await fetch(request, session: session)
    guard op.id == pending.body.id, op.amount == pending.body.amount,
      op.sender == pending.body.sender.rawValue, op.recipient == pending.body.recipient.rawValue
    else {
      throw BankError("Ответ сервера требует повторной проверки.")
    }
    return op
  }
  private static func fetch<T: Decodable>(_ input: URLRequest, session: URLSession) async throws
    -> T
  {
    var request = input
    request.timeoutInterval = 6
    request.httpShouldHandleCookies = false
    request.cachePolicy = .reloadIgnoringLocalCacheData
    let (data, response) = try await session.data(for: request)
    guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
    if [400, 403, 409, 422].contains(http.statusCode),
      let message = try? JSONDecoder().decode([String: String].self, from: data)["message"]
    {
      throw Rejection(message: message)
    }
    guard http.statusCode == 200 else { throw URLError(.badServerResponse) }
    return try JSONDecoder().decode(T.self, from: data)
  }
}
struct Rejection: LocalizedError {
  let message: String
  var errorDescription: String? { message }
}
