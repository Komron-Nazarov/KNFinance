//
//  LegalViews.swift
//  KNFinance
//
//  Документы, согласие при первом запуске и удаление данных.
//

import SwiftUI

/// Текст одного документа.
struct LegalPage: View {
  let document: LegalDocument

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        ForEach(document.sections) { section in
          VStack(alignment: .leading, spacing: 6) {
            Text(section.title).font(.headline).accessibilityAddTraits(.isHeader)
            Text(section.text).font(.subheadline).foregroundStyle(Ink.secondary)
              .fixedSize(horizontal: false, vertical: true)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(16).card(Radius.panel)
        }
        if document == .about {
          Link(destination: LegalDocument.repository) {
            Label("Открыть проект на GitHub", systemImage: "arrow.up.right").secondaryAction()
          }
          .buttonStyle(PressScaleStyle())
        }
        Text(LegalDocument.versionTitle).font(.footnote).foregroundStyle(Ink.secondary)
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .background(Ink.background)
    .navigationTitle(document.title)
    .navigationBarTitleDisplayMode(.inline)
  }
}

/// Список документов со ссылками на текст.
private struct LegalLinks: View {
  let documents: [LegalDocument]

  var body: some View {
    VStack(spacing: 0) {
      ForEach(documents) { document in
        NavigationLink {
          LegalPage(document: document).pushedScreen()
        } label: {
          HStack(spacing: 14) {
            MarkBadge(symbol: document.symbol, size: 36)
            VStack(alignment: .leading, spacing: 1) {
              Text(document.title).font(.subheadline.weight(.semibold))
              Text(document.summary).font(.caption).foregroundStyle(Ink.secondary)
            }
            Spacer(minLength: 6)
            Image(systemName: "chevron.right").font(.caption.weight(.semibold))
              .foregroundStyle(.tertiary).accessibilityHidden(true)
          }
          .padding(.horizontal, 14).padding(.vertical, 11).contentShape(Rectangle())
        }
        .accessibilityIdentifier("legal." + document.rawValue)
        if document != documents.last { RowDivider() }
      }
    }
    .buttonStyle(.plain)
    .card(Radius.panel)
  }
}

/// «Документы и данные» в профиле.
struct LegalView: View {
  let bank: Bank
  let authorize: (String) async -> Bool
  let erase: () -> Void
  @Environment(\.dismiss) private var dismiss
  @State private var confirming = false

  private var busy: Bool { bank.pending != nil || bank.sending }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 18) {
        SectionTitle("Документы")
        LegalLinks(documents: LegalDocument.allCases)

        SectionTitle("Мои данные")
        Button { confirming = true } label: {
          HStack(spacing: 14) {
            MarkBadge(symbol: "trash", size: 36)
            Text("Удалить мои данные").font(.subheadline.weight(.semibold)).foregroundStyle(Ink.redText)
            Spacer(minLength: 0)
          }
          .padding(14).card(Radius.panel).contentShape(Rectangle())
        }
        .buttonStyle(PressScaleStyle())
        .disabled(busy)
        .accessibilityIdentifier("legal.erase")
        Text(busy
          ? "Удаление станет доступно после проверки перевода."
          : "Сотрёт с этого iPhone операции, журнал, цель, шаблоны, настройки и PIN-код. Приложение откроется как после установки, с демо-историей.")
          .font(.footnote).foregroundStyle(Ink.secondary)
      }
      .padding(Space.screen).padding(.bottom, Space.belowBar)
    }
    .background(Ink.background)
    .navigationTitle("Документы и данные")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Удалить мои данные?", isPresented: $confirming) {
      Button("Удалить", role: .destructive) {
        Task {
          guard await authorize("Удаление данных") else { return }
          dismiss()
          erase()
        }
      }
      Button("Отмена", role: .cancel) {}
    } message: {
      Text(bank.remote
        ? "Данные на этом iPhone нельзя будет восстановить. Операции на демо-сервере останутся у его владельца."
        : "Данные на этом iPhone нельзя будет восстановить.")
    }
  }
}

/// Первый запуск: документы и два отдельных согласия. Заранее ничего не отмечено.
struct ConsentView: View {
  let accept: () -> Void
  @State private var agreed = false
  @State private var allowed = false

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 18) {
          VStack(alignment: .leading, spacing: 8) {
            Text("Прежде чем начать").font(.title2.weight(.bold)).accessibilityAddTraits(.isHeader)
            Text("KNFinance — демо мобильного банка. Деньги в нём вымышлены, а ваши данные хранятся на этом iPhone.")
              .font(.subheadline).opacity(0.8)
          }
          .heroCard()

          SectionTitle("Документы")
          LegalLinks(documents: [.privacy, .terms, .refund])

          SectionTitle("Согласие")
          VStack(spacing: 0) {
            ToggleRow(title: "Принимаю соглашение и политику конфиденциальности",
                      symbol: "checkmark.shield", isOn: $agreed)
              .accessibilityIdentifier("consent.terms")
            RowDivider()
            ToggleRow(title: "Мне есть 18 лет или есть разрешение родителей",
                      symbol: "person.2", isOn: $allowed)
              .accessibilityIdentifier("consent.age")
          }
          .card(Radius.panel)
        }
        .padding(Space.screen)
      }
      .background(Ink.background)
      .navigationTitle("KNFinance")
      .navigationBarTitleDisplayMode(.inline)
      .bottomAction("Продолжить", disabled: !(agreed && allowed), action: accept)
    }
    .interactiveDismissDisabled()
  }
}
