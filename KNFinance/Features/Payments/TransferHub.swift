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
  var authorize: (String) async -> Bool = { _ in true }
  @AppStorage("home.hideBalance") private var hideBalance = false
  @State private var draft: PaymentDraft?
  @State private var own = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        Button(action: send) { hero }
          .buttonStyle(PressScaleStyle())
          .disabled(!bank.ready || bank.pending != nil || bank.sending)
          .accessibilityLabel("Новый перевод")
          .bankEntrance()
        if bank.pending != nil { Label("Проверяем статус перевода", systemImage: "clock") }
        if let problem = bank.problem { Text(problem).foregroundStyle(Ink.secondary) }
        HStack(spacing: 10) {
          Button { own = true } label: { tile("Между своими", "arrow.left.arrow.right") }
            .buttonStyle(PressScaleStyle())
            .disabled(bank.remote || !bank.ready)
            .accessibilityIdentifier("transfers.own")
          NavigationLink {
            ReceiveQR(profile: bank.profile).bankEntrance().pushedScreen()
          } label: {
            tile("Получить", "arrow.down.left")
          }.buttonStyle(PressScaleStyle())
          Button(action: scan) { tile("По QR", "qrcode.viewfinder") }
            .buttonStyle(PressScaleStyle())
        }
        // Плитки одной высоты: растут вместе с крупным шрифтом.
        .fixedSize(horizontal: false, vertical: true)
        .bankEntrance(delay: 0.08)
        PaymentsSection(bank: bank) { draft = $0 }.bankEntrance(delay: 0.16)
        let transfers = bank.history.filter {
          Profile(rawValue: $0.sender) != nil && Profile(rawValue: $0.recipient) != nil
        }
        SectionTitle("Последние переводы").padding(.top, 6).bankEntrance(delay: 0.22)
        if transfers.isEmpty {
          ListStateView(
            kind: bank.historyState(
              empty: "Здесь появится первый перевод.", symbol: "arrow.left.arrow.right"),
            retry: { await bank.refresh() }
          )
          .card(Radius.panel)
          .bankEntrance(delay: 0.28)
        } else {
          let recent = Array(transfers.prefix(4))
          VStack(spacing: 0) {
            ForEach(Array(recent.enumerated()), id: \.element.id) { index, op in
              OperationRow(op: op, profile: bank.profile).padding(.horizontal, 14)
              if index < recent.count - 1 { Divider().overlay(Ink.hairline).padding(.leading, 66) }
            }
          }
          .padding(.vertical, 6)
          .card(Radius.panel)
          .bankEntrance(delay: 0.28)
        }
      }
      .padding(Space.screen)
      .padding(.bottom, Space.belowBar)
    }
    .background(Ink.background).buttonStyle(.plain).navigationTitle("Платежи")
    .sheet(item: $draft) { PaymentForm(bank: bank, draft: $0, authorize: authorize) }
    .sheet(isPresented: $own) { OwnTransferView(bank: bank) }
  }

  /// Главная плитка: графит, красная волна и гравировка как на карте.
  private var hero: some View {
    VStack(alignment: .leading, spacing: 34) {
      HStack(alignment: .top) {
        Image(systemName: "arrow.up.right").font(.system(size: 20, weight: .semibold)).accessibilityHidden(true)
          .frame(width: 50, height: 50)
          .background(Ink.red.gradient, in: Circle())
          .shadow(color: Ink.red.opacity(0.45), radius: 12, y: 4)
        Spacer()
        if bank.ready {
          VStack(alignment: .trailing, spacing: 3) {
            Text("ДОСТУПНО").font(.caption2.weight(.semibold)).tracking(1.4).opacity(0.55)
            Text(hideBalance ? "••••••" : money(bank.balance))
              .font(.subheadline.weight(.semibold)).monospacedDigit()
          }
        }
      }
      VStack(alignment: .leading, spacing: 4) {
        Text("Новый перевод").font(.system(.title, design: .default, weight: .bold))
        Text("Клиентам KNFinance · без комиссии").font(.subheadline).opacity(0.6)
      }
    }
    .padding(22).frame(maxWidth: .infinity, alignment: .leading)
    .foregroundStyle(Ink.heroText)
    .background {
      ZStack {
        LinearGradient(colors: [Ink.heroTop, Ink.heroBottom],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
        RadialGradient(colors: [Ink.heroGlow.opacity(0.55), .clear],
                       center: .topTrailing, startRadius: 0, endRadius: 260)
        Canvas { context, size in
          for index in 0..<14 {
            let inset = CGFloat(index) * 13
            let rect = CGRect(x: size.width * 0.52 + inset, y: -size.height * 0.4 + inset,
                              width: size.width * 0.9, height: size.width * 0.9)
            context.stroke(Path(ellipseIn: rect), with: .color(Ink.heroLine), lineWidth: 0.6)
          }
        }
      }
    }
    .clipShape(.rect(cornerRadius: Radius.hero, style: .continuous))
    .overlay(RoundedRectangle(cornerRadius: Radius.hero, style: .continuous)
      .strokeBorder(LinearGradient(colors: [Ink.heroText.opacity(0.16), Ink.heroText.opacity(0.03)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 0.7))
    .shadow(color: .black.opacity(0.25), radius: 18, y: 10)
    .float3D(radius: 28)
  }

  private func tile(_ title: String, _ symbol: String) -> some View {
    VStack(alignment: .leading, spacing: 14) {
      MarkBadge(symbol: symbol, size: 38)
      Text(title).font(.subheadline.weight(.semibold))
        .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
    }
    .padding(14)
    .frame(maxWidth: .infinity, minHeight: 112, maxHeight: .infinity, alignment: .topLeading)
    .card(Radius.panel)
  }
}
