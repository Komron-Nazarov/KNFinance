import Foundation
import SwiftUI
import UIKit

/// Чат поддержки с ботом-помощником и быстрыми ответами.
struct SupportChatView: View {
    struct Message: Identifiable, Hashable {
        enum Author { case user, bank }
        let id = UUID()
        let author: Author
        let text: String
        let date: Date
    }

    @State private var messages: [Message] = [
        Message(author: .bank, text: "Здравствуйте! Я виртуальный помощник KN Finance. Чем могу помочь?", date: .now),
    ]
    @State private var draft = ""
    @State private var isTyping = false
    @FocusState private var focused: Bool

    private let suggestions = ["Заблокировать карту", "Комиссия за перевод", "Как пополнить счёт", "Связаться с оператором"]

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Theme.Spacing.s) {
                    ForEach(messages) { message in
                        bubble(message).id(message.id)
                    }
                    if isTyping {
                        HStack {
                            ProgressView().padding(Theme.Spacing.s).glassEffect(.regular, in: .capsule)
                            Spacer()
                        }
                        .id("typing")
                    }
                }
                .padding(Theme.Spacing.m)
            }
            .defaultScrollAnchor(.bottom)
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) {
                withAnimation { proxy.scrollTo(messages.last?.id, anchor: .bottom) }
            }
        }
        .background(Theme.screenBackground)
        .safeAreaInset(edge: .bottom) { composer }
        .navigationTitle("Поддержка")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Link(destination: URL(string: "tel:+992446000000")!) {
                    Image(systemName: "phone.fill")
                }
                .accessibilityLabel("Позвонить в банк")
            }
        }
    }

    private func bubble(_ message: Message) -> some View {
        HStack {
            if message.author == .user { Spacer(minLength: 48) }
            VStack(alignment: message.author == .user ? .trailing : .leading, spacing: 4) {
                Text(message.text)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .foregroundStyle(message.author == .user ? Color.white : Color.primary)
                    .background {
                        if message.author == .user {
                            RoundedRectangle(cornerRadius: 20).fill(Theme.brandGradient)
                        } else {
                            RoundedRectangle(cornerRadius: 20).fill(.clear).glassEffect(.regular, in: .rect(cornerRadius: 20))
                        }
                    }
                Text(message.date.formatted(date: .omitted, time: .shortened))
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
            if message.author == .bank { Spacer(minLength: 48) }
        }
    }

    private var composer: some View {
        VStack(spacing: Theme.Spacing.xs) {
            ScrollView(.horizontal) {
                HStack {
                    ForEach(suggestions, id: \.self) { suggestion in
                        Button(suggestion) { send(suggestion) }
                            .buttonStyle(.glass)
                            .font(.footnote)
                    }
                }
                .padding(.horizontal, Theme.Spacing.m)
            }
            .scrollIndicators(.hidden)
            HStack(spacing: Theme.Spacing.xs) {
                TextField("Сообщение", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($focused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glassEffect(.regular, in: .rect(cornerRadius: 22))
                Button {
                    send(draft)
                } label: {
                    Image(systemName: "arrow.up")
                        .font(.headline)
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.glassProminent)
                .buttonBorderShape(.circle)
                .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel("Отправить")
            }
            .padding(.horizontal, Theme.Spacing.m)
        }
        .padding(.vertical, Theme.Spacing.xs)
    }

    private func send(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        messages.append(Message(author: .user, text: trimmed, date: .now))
        draft = ""
        isTyping = true
        Task {
            try? await Task.sleep(for: .seconds(1))
            isTyping = false
            messages.append(Message(author: .bank, text: SupportBot.reply(to: trimmed), date: .now))
        }
    }
}

/// Простые ответы помощника по ключевым словам.
nonisolated enum SupportBot {
    static func reply(to text: String) -> String {
        let lower = text.lowercased()
        if lower.contains("заблок") || lower.contains("украл") || lower.contains("потерял") {
            return "Карту можно заблокировать мгновенно: Главная → Карты → выберите карту → «Заблокировать». Разблокировать её можно там же."
        }
        if lower.contains("комисс") {
            return "Переводы между своими счетами и клиентам KN Finance — бесплатно. На карты других банков — 1% (минимум 3 смн), по номеру телефона в другие банки — 0,5%."
        }
        if lower.contains("пополн") {
            return "Пополнить счёт можно переводом с другой карты, через банкомат KN Finance или по реквизитам счёта — их можно скопировать на экране счёта."
        }
        if lower.contains("оператор") || lower.contains("человек") {
            return "Соединяю с оператором. Среднее время ответа — 2 минуты. Также можно позвонить по номеру +992 44 600 00 00."
        }
        if lower.contains("кешбэк") || lower.contains("кэшбэк") {
            return "Кешбэк начисляется 1-го числа каждого месяца на основной счёт. Процент зависит от карты — смотрите его в настройках карты."
        }
        return "Спасибо за обращение! Я передал вопрос специалисту, ответ придёт в этот чат."
    }
}
