import SwiftUI

enum BankTab: String {
  case home = "Главная"
  case card = "Карта"
  case history = "История"
  case profile = "Профиль"
  case more = "Ещё"

  var symbol: String {
    switch self {
    case .home: "house"
    case .card: "creditcard"
    case .history: "clock"
    case .profile: "person.crop.circle"
    case .more: "ellipsis.circle"
    }
  }
}

struct BankNavigationBar: View {
  @Binding var selection: BankTab
  let scan: () -> Void
  @Environment(\.dynamicTypeSize) private var typeSize
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    HStack(spacing: 0) {
      HStack(spacing: 0) {
        item(.home)
        item(.card)
      }.frame(maxWidth: .infinity)
      Button(action: scan) {
        Image(systemName: "qrcode.viewfinder")
          .font(.system(size: 24, weight: .semibold)).foregroundStyle(.white)
          .frame(width: 48, height: 48)
          .background(
            LinearGradient(
              colors: [Ink.red, Color(red: 0.65, green: 0, blue: 0.10)],
              startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 15)
          )
          .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(.white.opacity(0.2)))
      }
      .accessibilityLabel("QR-сканер").accessibilityIdentifier("nav.scan")
      HStack(spacing: 0) {
        item(.history)
        item(.profile)
        item(.more)
      }.frame(maxWidth: .infinity)
    }
    .padding(.horizontal, 4).padding(.vertical, 5)
    .background(.regularMaterial, in: .rect(cornerRadius: 22))
    .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.primary.opacity(0.14)))
    .shadow(color: .black.opacity(scheme == .dark ? 0.22 : 0.08), radius: 6, y: 2)
    .padding(.horizontal, 6).padding(.bottom, 2)
    .buttonStyle(.plain)
    .accessibilityElement(children: .contain).accessibilityIdentifier("bankNavigation")
  }

  private func item(_ tab: BankTab) -> some View {
    let selected = selection == tab
    return Button {
      selection = tab
    } label: {
      VStack(spacing: 3) {
        Image(systemName: tab.symbol)
          .symbolVariant(selected ? .fill : .none)
          .font(.system(size: 18, weight: selected ? .semibold : .regular))
        if !typeSize.isAccessibilitySize {
          Text(tab.rawValue).font(.caption2.weight(selected ? .semibold : .regular))
            .lineLimit(1).minimumScaleFactor(0.8)
        }
      }
      .foregroundStyle(selected ? Color.primary : .secondary)
      .frame(maxWidth: .infinity, minHeight: 46)
      .background(selected ? Color.primary.opacity(0.09) : .clear, in: .rect(cornerRadius: 14))
      .contentShape(Rectangle())
    }
    .accessibilityLabel(tab.rawValue)
    .accessibilityAddTraits(selected ? .isSelected : [])
    .accessibilityShowsLargeContentViewer { Label(tab.rawValue, systemImage: tab.symbol) }
  }
}
