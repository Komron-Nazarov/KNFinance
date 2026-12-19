import Foundation
import SwiftUI
import UIKit

/// Каталог платежей: шаблоны, категории услуг и поиск по поставщикам.
struct PaymentsView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router
    @State private var query = ""

    private var filteredProviders: [PaymentProvider] {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return [] }
        return store.providers.filter {
            $0.name.localizedCaseInsensitiveContains(text) || $0.category.title.localizedCaseInsensitiveContains(text)
        }
    }

    var body: some View {
        List {
            if query.isEmpty {
                Section {
                    GlassEffectContainer {
                        HStack(spacing: Theme.Spacing.s) {
                            QuickActionButton(title: "По телефону", systemImage: "phone.fill") {
                                router.present(.transfer(TransferPreset(mode: .phone)))
                            }
                            QuickActionButton(title: "На карту", systemImage: "creditcard.fill") {
                                router.present(.transfer(TransferPreset(mode: .card)))
                            }
                            QuickActionButton(title: "Свои счета", systemImage: "arrow.left.arrow.right") {
                                router.present(.transfer(TransferPreset(mode: .own)))
                            }
                            QuickActionButton(title: "QR", systemImage: "qrcode.viewfinder") {
                                router.present(.qrScanner)
                            }
                        }
                    }
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 0, bottom: 8, trailing: 0))
                } header: {
                    Text("Переводы")
                }

                if !store.templates.isEmpty {
                    Section {
                        ScrollView(.horizontal) {
                            HStack(spacing: Theme.Spacing.s) {
                                ForEach(store.templates) { template in
                                    TemplateTile(template: template, provider: store.provider(id: template.providerID))
                                        .onTapGesture {
                                            router.present(.payment(providerID: template.providerID, templateID: template.id))
                                        }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .scrollIndicators(.hidden)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    } header: {
                        HStack {
                            Text("Шаблоны")
                            Spacer()
                            NavigationLink("Все", value: Route.templates)
                                .font(.subheadline)
                                .textCase(nil)
                        }
                    }
                }

                Section("Оплата услуг") {
                    ForEach(PaymentCategory.allCases) { category in
                        DisclosureGroup {
                            ForEach(store.providers.filter { $0.category == category }) { provider in
                                providerButton(provider)
                            }
                        } label: {
                            Label {
                                Text(category.title)
                            } icon: {
                                CategoryIcon(systemImage: category.systemImage, color: Theme.brand, size: 32)
                            }
                        }
                    }
                }
            } else {
                Section("Результаты поиска") {
                    if filteredProviders.isEmpty {
                        ContentUnavailableView.search(text: query)
                    }
                    ForEach(filteredProviders) { provider in
                        providerButton(provider)
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(Theme.screenBackground)
        .navigationTitle("Платежи")
        .searchable(text: $query, prompt: "Поиск услуг и организаций")
    }

    private func providerButton(_ provider: PaymentProvider) -> some View {
        Button {
            router.present(.payment(providerID: provider.id, templateID: nil))
        } label: {
            HStack {
                CategoryIcon(systemImage: provider.category.systemImage, color: .secondary, size: 32)
                VStack(alignment: .leading) {
                    Text(provider.name).foregroundStyle(.primary)
                    if provider.commissionPercent > 0 {
                        Text("Комиссия \(provider.commissionPercent.formatted())%")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("Без комиссии")
                            .font(.caption)
                            .foregroundStyle(Theme.income)
                    }
                }
            }
        }
    }
}

/// Плитка шаблона платежа.
struct TemplateTile: View {
    let template: PaymentTemplate
    let provider: PaymentProvider?

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
            CategoryIcon(systemImage: provider?.category.systemImage ?? "doc.text", color: Theme.brand, size: 36)
            Text(template.name)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Text(Money(template.amount, .tjs).formatted(hideFraction: true))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(width: 130, alignment: .leading)
        .glassCard(padding: Theme.Spacing.s)
    }
}

/// Управление шаблонами.
struct TemplatesView: View {
    @Environment(BankStore.self) private var store
    @Environment(AppRouter.self) private var router

    var body: some View {
        List {
            ForEach(store.templates) { template in
                Button {
                    router.present(.payment(providerID: template.providerID, templateID: template.id))
                } label: {
                    HStack {
                        CategoryIcon(systemImage: store.provider(id: template.providerID)?.category.systemImage ?? "doc.text", color: Theme.brand, size: 36)
                        VStack(alignment: .leading) {
                            Text(template.name).foregroundStyle(.primary)
                            Text(store.provider(id: template.providerID)?.name ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text(Money(template.amount, .tjs).formatted())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .onDelete { store.deleteTemplates(at: $0) }
        }
        .overlay {
            if store.templates.isEmpty {
                ContentUnavailableView("Нет шаблонов", systemImage: "doc.on.doc", description: Text("Сохраните платёж как шаблон после оплаты."))
            }
        }
        .navigationTitle("Шаблоны")
        .toolbar { EditButton() }
    }
}
