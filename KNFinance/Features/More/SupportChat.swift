//
//  SupportChat.swift
//  KNFinance
//
//  Чат поддержки: бот отвечает на частые вопросы, по запросу подключается оператор.
//  Ответы локальные, поэтому чат работает и в симуляторе без сети.
//

import SwiftUI

struct ChatMessage: Identifiable, Equatable {
  enum Author: Equatable { case user, bot, agent }
  let id = UUID()
  let author: Author
  let text: String
  var time = Date.now
}

enum SupportBot {
  struct Topic: Identifiable, Hashable {
    let id: String
    let question: String
    let answer: String
  }

  static let topics: [Topic] = [
    Topic(id: "topup", question: "Как пополнить счёт?",
          answer: "Попросите отправителя отсканировать ваш QR: «Ещё → Мой QR». Можно указать сумму заранее — она подставится сама."),
    Topic(id: "transfer", question: "Перевод не дошёл",
          answer: "Переводы внутри KNFinance приходят мгновенно. Проверьте статус в «Истории»: если там есть квитанция, деньги уже у получателя. Если он ещё проверяется, на главной будет отметка об ожидании. Нет ни квитанции, ни отметки — деньги не списаны."),
    Topic(id: "card", question: "Как заблокировать карту?",
          answer: "Главная → коснитесь карты → «Заблокировать карту». Разблокировать можно там же в любой момент."),
    Topic(id: "limit", question: "Где изменить лимиты?",
          answer: "Откройте карту и пролистайте до «Управление картой» — там дневной лимит."),
    Topic(id: "rates", question: "Откуда курсы валют?",
          answer: "Курсы обновляются автоматически по рыночным данным, пока открыт экран курсов и при каждом возвращении в приложение."),
    Topic(id: "pin", question: "Забыл PIN-код",
          answer: "На экране входа нажмите «Забыли PIN-код?», подтвердите, что это вы, через Face ID или код-пароль iPhone и придумайте новый PIN. История и карты останутся на месте."),
  ]

  /// Ответ на свободный вопрос: ищем тему по ключевым словам.
  static func reply(to text: String) -> String? {
    let lower = text.lowercased()
    let keys: [(String, [String])] = [
      ("topup", ["пополн", "qr", "получить"]),
      ("transfer", ["перевод", "не приш", "не дош"]),
      ("card", ["блок", "карт"]),
      ("limit", ["лимит"]),
      ("rates", ["курс", "валют", "доллар"]),
      ("pin", ["pin", "пин", "код"]),
    ]
    for (id, words) in keys where words.contains(where: lower.contains) {
      return topics.first { $0.id == id }?.answer
    }
    return nil
  }
}

struct SupportChat: View {
  @State private var messages: [ChatMessage] = [
    ChatMessage(author: .bot, text: "Здравствуйте! Я помощник KNFinance. Выберите вопрос или напишите свой — отвечу сразу."),
  ]
  @State private var typing: ChatMessage.Author?
  @State private var agent = false
  @State private var input = ""
  @FocusState private var focused: Bool
  @Environment(\.accessibilityReduceMotion) private var reduce

  var body: some View {
    VStack(spacing: 0) {
      ScrollViewReader { proxy in
        ScrollView {
          LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(messages) { message in
              bubble(message).id(message.id)
                .transition(.asymmetric(insertion: .scale(scale: 0.9, anchor: message.author == .user ? .bottomTrailing : .bottomLeading)
                  .combined(with: .opacity), removal: .opacity))
            }
            if let typing {
              TypingBubble(agent: typing == .agent).id("typing").transition(.opacity)
            }
            if !agent && typing == nil {
              suggestions.id("suggestions").padding(.top, 6)
            }
          }
          .padding(16)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: messages.count) { scroll(proxy) }
        .onChange(of: typing) { scroll(proxy) }
      }
      composer
    }
    .background(Ink.background)
    .navigationTitle(agent ? "Оператор" : "Поддержка")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .principal) {
        VStack(spacing: 1) {
          Text(agent ? "Фарангис, демо-оператор" : "Поддержка KNFinance").font(.subheadline.weight(.semibold))
          HStack(spacing: 4) {
            Circle().fill(Ink.positive).frame(width: 6, height: 6)
            Text(agent ? "демо-чат, готовые ответы" : "демо-чат, отвечает бот").font(.caption2).foregroundStyle(.secondary)
          }
        }
      }
    }
    .sensoryFeedback(.impact(weight: .light), trigger: messages.count)
  }

  private func scroll(_ proxy: ScrollViewProxy) {
    withAnimation(reduce ? nil : .snappy(duration: 0.25)) {
      if typing != nil { proxy.scrollTo("typing", anchor: .bottom) } else if let last = messages.last {
        proxy.scrollTo(last.id, anchor: .bottom)
      }
    }
  }

  private var suggestions: some View {
    VStack(alignment: .trailing, spacing: 8) {
      ForEach(SupportBot.topics) { topic in
        Button { ask(topic) } label: {
          Text(topic.question).font(.subheadline.weight(.medium))
            .padding(.horizontal, 14).padding(.vertical, 9)
            .background(Ink.surface, in: Capsule())
            .overlay(Capsule().strokeBorder(Ink.red.opacity(0.35), lineWidth: 0.8))
        }
        .buttonStyle(PressScaleStyle())
      }
      Button(action: callAgent) {
        Label("Связаться с оператором", systemImage: "person.wave.2.fill")
          .font(.subheadline.weight(.semibold)).foregroundStyle(.white)
          .padding(.horizontal, 16).padding(.vertical, 10)
          .background(Ink.red.gradient, in: Capsule())
      }
      .buttonStyle(PressScaleStyle())
      .accessibilityIdentifier("support.agent")
    }
    .frame(maxWidth: .infinity, alignment: .trailing)
  }

  private func bubble(_ message: ChatMessage) -> some View {
    let mine = message.author == .user
    return HStack(alignment: .bottom, spacing: 8) {
      if mine { Spacer(minLength: 48) } else { avatar(message.author) }
      VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
        Text(message.text).font(.subheadline)
          .foregroundStyle(mine ? .white : .primary)
        Text(message.time, format: .dateTime.hour().minute())
          .font(.caption2).foregroundStyle(mine ? AnyShapeStyle(.white.opacity(0.7)) : AnyShapeStyle(.secondary))
      }
      .padding(.horizontal, 13).padding(.vertical, 9)
      .background {
        if mine {
          UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 18, bottomTrailingRadius: 5,
                                 topTrailingRadius: 18, style: .continuous).fill(Ink.red.gradient)
        } else {
          UnevenRoundedRectangle(topLeadingRadius: 18, bottomLeadingRadius: 5, bottomTrailingRadius: 18,
                                 topTrailingRadius: 18, style: .continuous).fill(Ink.surface)
        }
      }
      if !mine { Spacer(minLength: 48) }
    }
  }

  private func avatar(_ author: ChatMessage.Author) -> some View {
    Group {
      if author == .agent {
        Text("Ф").font(.caption.weight(.bold)).foregroundStyle(.white)
          .frame(width: 28, height: 28).background(Tone.plum[0], in: Circle())
      } else {
        Color.primary.opacity(0.85)
          .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
          .frame(width: 16, height: 16)
          .frame(width: 28, height: 28).background(Ink.raised, in: Circle())
      }
    }
    .accessibilityHidden(true)
  }

  private var composer: some View {
    HStack(spacing: 10) {
      TextField(agent ? "Сообщение оператору" : "Ваш вопрос", text: $input, axis: .vertical)
        .lineLimit(1...4)
        .focused($focused)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Ink.surface, in: .rect(cornerRadius: Radius.panel, style: .continuous))
        .accessibilityIdentifier("support.input")
      Button(action: send) {
        Image(systemName: "arrow.up").font(.system(size: 15, weight: .bold)).foregroundStyle(.white)
          .frame(width: 38, height: 38)
          .background(input.trimmingCharacters(in: .whitespaces).isEmpty ? AnyShapeStyle(Color.secondary.opacity(0.4)) : AnyShapeStyle(Ink.red.gradient), in: Circle())
      }
      .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty)
      .accessibilityLabel("Отправить")
    }
    .padding(.horizontal, 14).padding(.top, 8).padding(.bottom, 10)
    .background(.bar)
  }

  // MARK: - Логика

  private func post(_ message: ChatMessage) {
    withAnimation(reduce ? nil : .snappy(duration: 0.28)) { messages.append(message) }
  }

  private func respond(as author: ChatMessage.Author, after seconds: Double, _ text: String) {
    withAnimation(reduce ? nil : .snappy(duration: 0.2)) { typing = author }
    Task {
      try? await Task.sleep(for: .seconds(seconds))
      withAnimation(reduce ? nil : .snappy(duration: 0.2)) { typing = nil }
      post(ChatMessage(author: author, text: text))
    }
  }

  private func ask(_ topic: SupportBot.Topic) {
    post(ChatMessage(author: .user, text: topic.question))
    respond(as: .bot, after: 0.7, topic.answer)
  }

  private func callAgent() {
    post(ChatMessage(author: .user, text: "Соедините с оператором"))
    agent = true
    respond(as: .bot, after: 0.5, "Это демо-чат: дальше ответит сценарий, а не живой человек.")
    Task {
      try? await Task.sleep(for: .seconds(1.4))
      respond(as: .agent, after: 1.4, "Здравствуйте! Меня зовут Фарангис. Опишите, пожалуйста, что случилось — помогу разобраться.")
    }
  }

  private func send() {
    let text = input.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !text.isEmpty else { return }
    input = ""
    post(ChatMessage(author: .user, text: text))
    if agent {
      respond(as: .agent, after: 1.6, "Спасибо, вопрос получен. В демо-версии на этом разговор заканчивается: в настоящем банке здесь ответил бы специалист.")
    } else if let answer = SupportBot.reply(to: text) {
      respond(as: .bot, after: 0.7, answer)
    } else {
      respond(as: .bot, after: 0.7, "Пока не знаю точного ответа. Выберите тему из списка или откройте демо-чат с оператором.")
    }
  }
}

/// Индикатор «печатает…» из трёх точек.
private struct TypingBubble: View {
  let agent: Bool
  @State private var phase = false

  var body: some View {
    HStack(spacing: 5) {
      ForEach(0..<3, id: \.self) { index in
        Circle().fill(Color.secondary).frame(width: 7, height: 7)
          .opacity(phase ? 1 : 0.3)
          .animation(.easeInOut(duration: 0.5).repeatForever().delay(Double(index) * 0.15), value: phase)
      }
    }
    .padding(.horizontal, 14).padding(.vertical, 12)
    .background(Ink.surface, in: .rect(cornerRadius: Radius.card, style: .continuous))
    .padding(.leading, 36)
    .onAppear { phase = true }
    .accessibilityLabel(agent ? "Оператор печатает" : "Бот печатает")
  }
}
