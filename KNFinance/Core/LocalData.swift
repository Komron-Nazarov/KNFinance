//
//  LocalData.swift
//  KNFinance
//
//  Всё, что приложение оставляет на устройстве, и полное удаление этих данных.
//

import Foundation

enum LocalData {
  /// Разделы ключей приложения в UserDefaults. Новый раздел нужно добавить сюда,
  /// иначе «Удалить мои данные» его пропустит.
  static let sections = [
    "bank.", "goal.v1.", "card.", "ledger.", "rates.", "home.", "features.", "appearance.",
    "lock.", "security.", "legal.",
  ]

  static func erase(from stores: [UserDefaults]) {
    for store in stores {
      for key in store.dictionaryRepresentation().keys
      where sections.contains(where: { key.hasPrefix($0) }) {
        store.removeObject(forKey: key)
      }
    }
    removeStatements()
    URLCache.shared.removeAllCachedResponses()
    HTTPCookieStorage.shared.removeCookies(since: .distantPast)
  }

  /// Выписки в PDF лежат во временной папке, пока их не очистит система.
  private static func removeStatements() {
    let files = FileManager.default
    let folder = files.temporaryDirectory
    let names = (try? files.contentsOfDirectory(atPath: folder.path)) ?? []
    for name in names where name.hasPrefix("KNFinance-") && name.hasSuffix(".pdf") {
      try? files.removeItem(at: folder.appendingPathComponent(name))
    }
  }
}
