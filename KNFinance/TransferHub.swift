////
////  TransferHub.swift
////  KNFinance
////
////  Created by Komron Nazarov on 05/12/26.
////
//
//import SwiftUI
//
//struct TransferHub: View {
//  let bank: Bank
//  let send, scan: () -> Void
//
//  var body: some View {
//    ScrollView {
//      VStack(alignment: .leading, spacing: 20) {
//        Button(action: send) {
//          VStack(alignment: .leading, spacing: 36) {
//            Image(systemName: "arrow.up.right").font(.title.weight(.semibold))
//              .padding(12).overlay(Circle().stroke(.white.opacity(0.65)))
//            Text("Новый перевод").font(.title.bold())
//          }.padding(22).frame(maxWidth: .infinity, alignment: .leading)
//            .foregroundStyle(.white)
//            .background {
//              ZStack {
//                LinearGradient(
//                  colors: [Color(red: 0.52, green: 0, blue: 0.12), Ink.red],
//                  startPoint: .bottomLeading, endPoint: .topTrailing)
//                Canvas { context, size in
//                  for index in 0..<9 {
//                    let x = size.width * 0.47 + CGFloat(index) * 10
//                    var route = Path()
//                    route.move(to: CGPoint(x: x, y: size.height))
//                    route.addQuadCurve(
//                      to: CGPoint(x: size.width + 5, y: CGFloat(index) * 8 - 26),
//                      control: CGPoint(x: x, y: 12))
//                    context.stroke(route, with: .color(.white.opacity(0.20)), lineWidth: 1)
//                  }
//                }
//              }
//            }.clipShape(.rect(cornerRadius: 26))
//        }.disabled(!bank.ready || bank.pending != nil || bank.sending).bankEntrance()
//        if bank.pending != nil { Label("Проверяем статус перевода", systemImage: "clock") }
//        if let problem = bank.problem { Text(problem).foregroundStyle(.secondary) }
//        HStack(alignment: .top) {
//          NavigationLink {
//            ReceiveQR(profile: bank.profile).bankEntrance()
//          } label: {
//            tile("Получить", "arrow.down.left")
//          }
//          Button(action: scan) { tile("По QR", "qrcode.viewfinder") }
//        }
//        .bankEntrance(delay: 0.06)
//        let transfers = bank.history.filter {
//          Profile(rawValue: $0.sender) != nil && Profile(rawValue: $0.recipient) != nil
//        }
//        Text("Последние переводы").font(.title3.bold()).bankEntrance(delay: 0.12)
//        if transfers.isEmpty {
//          Text("Здесь появится первый перевод.").foregroundStyle(.secondary)
//        } else {
//          ForEach(transfers.prefix(4)) { OperationRow(op: $0, profile: bank.profile).bankEntrance(delay: 0.15) }
//        }
//      }.padding(20)
//    }.background(Ink.background).buttonStyle(.plain).navigationTitle("Переводы")
//  }
//
//  private func tile(_ title: String, _ symbol: String) -> some View {
//    VStack(alignment: .leading, spacing: 14) {
//      Image(systemName: symbol).font(.title2)
//      Text(title).font(.headline)
//    }.padding().frame(maxWidth: .infinity, alignment: .leading)
//      .background(Ink.surface, in: .rect(cornerRadius: 20))
//  }
//}
//
//  TransferHub.swift
//  KNFinance
//
//  Created by Komron Nazarov on 05/12/26.
//

import SwiftUI

/// Общий стиль нажатия: лёгкое «проседание» и затухание для отключённых кнопок.
struct PressScaleStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.isEnabled) private var isEnabled

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
      .opacity(!isEnabled ? 0.5 : (configuration.isPressed ? 0.92 : 1))
      .animation(
        reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.75),
        value: configuration.isPressed)
  }
}

struct TransferHub: View {
  let bank: Bank
  let send, scan: () -> Void
  @AppStorage("home.hideBalance") private var hideBalance = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Button(action: send) { hero }
          .buttonStyle(PressScaleStyle())
          .disabled(!bank.ready || bank.pending != nil || bank.sending)
          .bankEntrance()
        if bank.pending != nil { Label("Проверяем статус перевода", systemImage: "clock") }
        if let problem = bank.problem { Text(problem).foregroundStyle(.secondary) }
        HStack(alignment: .top, spacing: 12) {
          NavigationLink {
            ReceiveQR(profile: bank.profile).bankEntrance()
          } label: {
            tile("Получить", "arrow.down.left")
          }.buttonStyle(PressScaleStyle())
          Button(action: scan) { tile("По QR", "qrcode.viewfinder") }
            .buttonStyle(PressScaleStyle())
        }
        .bankEntrance(delay: 0.12)
        let transfers = bank.history.filter {
          Profile(rawValue: $0.sender) != nil && Profile(rawValue: $0.recipient) != nil
        }
        Text("Последние переводы").font(.title3.bold()).bankEntrance(delay: 0.24)
        if transfers.isEmpty {
          VStack(spacing: 10) {
            Image(systemName: "arrow.left.arrow.right")
              .font(.system(size: 26, weight: .medium)).foregroundStyle(.secondary)
            Text("Здесь появится первый перевод.").foregroundStyle(.secondary)
          }
          .frame(maxWidth: .infinity).padding(.vertical, 28)
          .background(Ink.surface, in: .rect(cornerRadius: 20))
          .bankEntrance(delay: 0.36)
        } else {
          let recent = Array(transfers.prefix(4))
          VStack(spacing: 0) {
            ForEach(Array(recent.enumerated()), id: \.element.id) { index, op in
              OperationRow(op: op, profile: bank.profile).padding(.horizontal, 14)
              if index < recent.count - 1 { Divider().padding(.leading, 64) }
            }
          }
          .padding(.vertical, 6)
          .background(Ink.surface, in: .rect(cornerRadius: 20))
          .bankEntrance(delay: 0.36)
        }
      }
      .padding(20)
      // Запас снизу, чтобы список не прятался под док.
      .padding(.bottom, 56)
    }.background(Ink.background).buttonStyle(.plain).navigationTitle("Переводы")
  }

  private var hero: some View {
    VStack(alignment: .leading, spacing: 30) {
      HStack(alignment: .top) {
        Image(systemName: "arrow.up.right").font(.title2.weight(.semibold))
          .frame(width: 52, height: 52)
          .background(.white.opacity(0.16), in: Circle())
          .overlay(Circle().strokeBorder(.white.opacity(0.40)))
        Spacer()
        if bank.ready {
          VStack(alignment: .trailing, spacing: 2) {
            Text("Доступно").font(.caption).opacity(0.75)
            Text(hideBalance ? "••••••" : money(bank.balance))
              .font(.subheadline.weight(.semibold)).monospacedDigit()
          }
        }
      }
      VStack(alignment: .leading, spacing: 4) {
        Text("Новый перевод").font(.title.bold())
        Text("Без комиссии").font(.subheadline).opacity(0.8)
      }
    }
    .padding(22).frame(maxWidth: .infinity, alignment: .leading)
    .foregroundStyle(.white)
    .background {
      ZStack {
        LinearGradient(
          colors: [Color(red: 0.52, green: 0, blue: 0.12), Ink.red],
          startPoint: .bottomLeading, endPoint: .topTrailing)
        RadialGradient(
          colors: [.white.opacity(0.22), .clear],
          center: .topTrailing, startRadius: 0, endRadius: 240)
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
    }
    .clipShape(.rect(cornerRadius: 26))
    .shadow(color: Ink.red.opacity(0.35), radius: 18, y: 10)
  }

  private func tile(_ title: String, _ symbol: String) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      Image(systemName: symbol).font(.system(size: 18, weight: .semibold))
        .foregroundStyle(Ink.red)
        .frame(width: 40, height: 40)
        .background(Ink.red.opacity(0.12), in: Circle())
      Text(title).font(.headline)
    }
    .padding(16)
    .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
    .background(Ink.surface, in: .rect(cornerRadius: 20))
  }
}
