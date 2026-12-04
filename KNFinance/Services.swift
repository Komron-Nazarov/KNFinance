import SwiftUI

enum ServicePage: String, CaseIterable {
  case receive = "Мой QR"
  case settings = "Настройки"
  case preferences = "Параметры главной"
  case help = "Помощь"
  var icon: String {
    switch self {
    case .receive: "qrcode"
    case .settings: "gearshape"
    case .preferences: "slider.horizontal.3"
    case .help: "questionmark.circle"
    }
  }
}

struct Services: View {
  let bank: Bank
  @Binding var path: [ServicePage]
  @Binding var theme: AppTheme
  let scan, configure: () -> Void
  @AppStorage("home.recentCount") private var recentCount = 3
  var body: some View {
    NavigationStack(path: $path) {
      List {
        Section("Платежи") {
          Button(action: scan) { Label("QR-сканер", systemImage: "viewfinder") }
          link(.receive)
        }
        Section("Приложение") {
          link(.settings)
          link(.preferences)
          link(.help)
        }
      }.navigationTitle("Ещё")
        .navigationDestination(for: ServicePage.self) { page in
          switch page {
          case .receive: ReceiveQR(profile: bank.profile)
          case .preferences:
            Form {
              Section("Последние операции") {
                Picker("Количество на главной", selection: $recentCount) {
                  ForEach([1, 3, 5], id: \.self) { Text(String($0)).tag($0) }
                }.pickerStyle(.segmented)
              }
            }.navigationTitle(page.rawValue)
          case .settings:
            Form {
              Picker("Тема", selection: $theme) {
                ForEach(AppTheme.allCases, id: \.self) { Text($0.title).tag($0) }
              }
              Button(action: configure) { Label("Демопрофиль и API", systemImage: "network") }
              link(.preferences)
            }.navigationTitle(page.rawValue)
          case .help:
            List {
              DisclosureGroup("Как получить перевод по QR?") {
                Text(
                  "Откройте «Ещё → Мой QR». Укажите сумму по желанию и покажите код отправителю или поделитесь изображением."
                )
              }
              DisclosureGroup("Как перевести между телефонами?") {
                Text(
                  "Выберите один демосервер и разные профили на устройствах. Отправитель сканирует код и подтверждает перевод. Квитанция появится в истории."
                )
              }
              DisclosureGroup("Что делать без камеры?") {
                Text(
                  "В сканере выберите изображение из фото или нажмите «Считать демо-код», чтобы пройти сценарий с суммой 120 с."
                )
              }
            }.navigationTitle(page.rawValue)
          }
        }
    }
  }
  private func link(_ page: ServicePage) -> some View {
    NavigationLink(value: page) { Label(page.rawValue, systemImage: page.icon) }
  }
}
