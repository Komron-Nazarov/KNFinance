//
//  TransferHub.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

import SwiftUI

struct TransferHub: View {
  let bank: Bank
  let send, scan: () -> Void

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Button(action: send) {
          VStack(alignment: .leading, spacing: 36) {
            Image(systemName: "arrow.up.right").font(.title.weight(.semibold))
              .padding(12).overlay(Circle().stroke(.white.opacity(0.65)))
            Text("Новый перевод").font(.title.bold())
          }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white)
            .background {
              ZStack {
                LinearGradient(
                  colors: [Color(red: 0.52, green: 0, blue: 0.12), Ink.red],
                  startPoint: .bottomLeading, endPoint: .topTrailing)
                Canvas { context, size in
                  for index in 0..<9 {
                    let x = size.width * 0.47 + CGFloat(index) * 10
                    var route = Path()
                    route.move(to: CGPoint(x: x, y: size.height))
                    route.addQuadCurve(
                      to: CGPoint(x: size.width + 5, y: CGFloat(index) * 8 - 26),
                      control: CGPoint(x: x, y: 12))
                    context.stroke(route, with: .color(.white.opacity(0.20)), lineWidth: 1)
                  }
                }
              }
            }.clipShape(.rect(cornerRadius: 26))
        }.disabled(!bank.ready || bank.pending != nil || bank.sending)
        if bank.pending != nil { Label("Проверяем статус перевода", systemImage: "clock") }
        if let problem = bank.problem { Text(problem).foregroundStyle(.secondary) }
        HStack(alignment: .top) {
          NavigationLink {
            ReceiveQR(profile: bank.profile)
          } label: {
            tile("Получить", "arrow.down.left")
          }
          Button(action: scan) { tile("По QR", "qrcode.viewfinder") }
        }
        let transfers = bank.history.filter {
          Profile(rawValue: $0.sender) != nil && Profile(rawValue: $0.recipient) != nil
        }
        Text("Последние переводы").font(.title3.bold())
        if transfers.isEmpty {
          Text("Здесь появится первый перевод.").foregroundStyle(.secondary)
        } else {
          ForEach(transfers.prefix(4)) { OperationRow(op: $0, profile: bank.profile) }
        }
      }.padding(20)
    }.background(Ink.background).buttonStyle(.plain).navigationTitle("Переводы")
  }

  private func tile(_ title: String, _ symbol: String) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Image(systemName: symbol).font(.title2)
      Text(title).font(.headline)
    }.padding().frame(maxWidth: .infinity, alignment: .leading)
      .background(Ink.surface, in: .rect(cornerRadius: 20))
  }
}
