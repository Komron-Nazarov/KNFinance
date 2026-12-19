//
//  Statement.swift
//  KNFinance
//
//  Выписка по счёту в PDF.
//

import Foundation
import UIKit

enum StatementPDF {
  /// Формирует выписку A4 и возвращает путь к временному файлу.
  static func render(
    _ operations: [Operation], profile: Profile, now: Date = .now
  ) throws -> URL {
    let page = CGRect(x: 0, y: 0, width: 595, height: 842)
    let margin: CGFloat = 40
    let red = UIColor(red: 0.88, green: 0, blue: 0.14, alpha: 1)
    let locale = Locale(identifier: "ru_RU")
    let sorted = operations.sorted { $0.date > $1.date }
    let income = sorted.filter { $0.recipient == profile.rawValue }.reduce(0) { $0 + $1.amount }
    let outgoing = sorted.filter { $0.sender == profile.rawValue }.reduce(0) { $0 + $1.amount }

    func text(_ string: String, _ size: CGFloat, _ weight: UIFont.Weight = .regular,
              _ color: UIColor = .black) -> NSAttributedString {
      NSAttributedString(string: string, attributes: [
        .font: UIFont.systemFont(ofSize: size, weight: weight), .foregroundColor: color,
      ])
    }

    let renderer = UIGraphicsPDFRenderer(bounds: page, format: {
      let format = UIGraphicsPDFRendererFormat()
      format.documentInfo = [
        kCGPDFContextTitle as String: "Выписка KNFinance",
        kCGPDFContextCreator as String: "KNFinance",
      ]
      return format
    }())
    let data = renderer.pdfData { context in
      var y: CGFloat = 0
      func newPage() {
        context.beginPage()
        red.setFill()
        UIRectFill(CGRect(x: 0, y: 0, width: page.width, height: 6))
        y = margin
      }
      newPage()
      text("KNFinance", 22, .bold, red).draw(at: CGPoint(x: margin, y: y))
      text("Выписка по счёту", 13, .medium, .darkGray)
        .draw(at: CGPoint(x: margin, y: y + 30))
      let stamp = now.formatted(.dateTime.locale(locale).day().month(.wide).year().hour().minute())
      text("Сформирована \(stamp)", 10, .regular, .gray).draw(at: CGPoint(x: margin, y: y + 50))
      y += 84
      text("Владелец: \(profile.cardholder)", 11, .medium).draw(at: CGPoint(x: margin, y: y))
      text("Счёт: TJ•• •••• •••• \(profile.digits)", 11).draw(at: CGPoint(x: margin, y: y + 16))
      text("Поступления: \(money(income))", 11, .semibold, UIColor.systemGreen)
        .draw(at: CGPoint(x: 330, y: y))
      text("Списания: \(money(outgoing))", 11, .semibold, red).draw(at: CGPoint(x: 330, y: y + 16))
      y += 48
      let columns: [CGFloat] = [margin, margin + 110, margin + 340]
      func header() {
        UIColor(white: 0.95, alpha: 1).setFill()
        UIRectFill(CGRect(x: margin - 6, y: y - 4, width: page.width - 2 * margin + 12, height: 22))
        text("Дата", 9, .semibold, .darkGray).draw(at: CGPoint(x: columns[0], y: y))
        text("Операция", 9, .semibold, .darkGray).draw(at: CGPoint(x: columns[1], y: y))
        text("Сумма", 9, .semibold, .darkGray).draw(at: CGPoint(x: columns[2] + 80, y: y))
        y += 26
      }
      header()
      for op in sorted {
        if y > page.height - margin - 30 {
          newPage()
          header()
        }
        let incoming = op.recipient == profile.rawValue
        let date = op.time.formatted(.dateTime.locale(locale).day().month(.twoDigits).year().hour().minute())
        text(date, 9, .regular, .darkGray).draw(at: CGPoint(x: columns[0], y: y))
        let title = op.counterparty(profile) + (op.detail.map { " · " + $0 } ?? "")
        text(title, 10, .medium).draw(
          in: CGRect(x: columns[1], y: y, width: 220, height: 14))
        let amount = text((incoming ? "+" : "−") + money(op.amount), 10, .semibold,
                          incoming ? UIColor.systemGreen : .black)
        let width = amount.size().width
        amount.draw(at: CGPoint(x: page.width - margin - width, y: y))
        y += 14
        text(op.category(for: profile).title, 8, .regular, .gray).draw(at: CGPoint(x: columns[1], y: y))
        y += 16
        UIColor(white: 0.9, alpha: 1).setFill()
        UIRectFill(CGRect(x: margin, y: y - 4, width: page.width - 2 * margin, height: 0.5))
      }
      if sorted.isEmpty {
        text("Операций за период нет.", 11, .regular, .gray).draw(at: CGPoint(x: margin, y: y))
      }
      text("Демонстрационный документ. Не является банковской выпиской.", 8, .regular, .gray)
        .draw(at: CGPoint(x: margin, y: page.height - margin))
    }
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("KNFinance-выписка-\(profile.rawValue).pdf")
    try data.write(to: url, options: .atomic)
    return url
  }
}
