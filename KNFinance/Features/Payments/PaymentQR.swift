//
//  PaymentQR.swift
//  KNFinance
//
//  Created by Komron Nazarov on 04/12/26.
//

import AVFoundation
import CoreImage.CIFilterBuiltins
import PhotosUI
import SwiftUI
import Vision
import VisionKit

struct PaymentQR: Identifiable {
  private static let renderContext = CIContext()
  let recipient: Profile
  let amount: Int64?
  var id: String { payload }
  var payload: String {
    "knfinance://pay/" + recipient.rawValue + (amount.map { "?dirams=" + String($0) } ?? "")
  }

  init(recipient: Profile, amount: Int64? = nil) {
    self.recipient = recipient
    self.amount = amount
  }

  init(reading text: String, sender: Profile) throws {
    guard text.count <= 128, let url = URLComponents(string: text),
      url.scheme == "knfinance", url.host == "pay",
      let recipient = Profile(rawValue: String(url.path.dropFirst()))
    else { throw BankError("Это не платёжный QR-код KNFinance.") }
    self.recipient = recipient
    if let item = url.queryItems?.first {
      guard item.name == "dirams", let raw = item.value, let n = Int64(raw),
        (1...99_999_999_999_999).contains(n)
      else { throw BankError("Некорректная сумма в коде.") }
      amount = n
    } else {
      amount = nil
    }
    guard payload == text else { throw BankError("Формат кода не поддерживается.") }
    guard recipient != sender else { throw BankError("Это ваш QR-код. Выберите код получателя.") }
  }

  func image() -> UIImage? {
    let filter = CIFilter.qrCodeGenerator()
    filter.message = Data(payload.utf8)
    filter.correctionLevel = "M"
    guard let output = filter.outputImage else { return nil }
    let bounds = output.extent.insetBy(dx: -4, dy: -4)
    let padded = output.composited(over: CIImage(color: .white)).cropped(to: bounds)
      .transformed(by: CGAffineTransform(scaleX: 12, y: 12))
    return Self.renderContext.createCGImage(padded, from: padded.extent).map {
      UIImage(cgImage: $0)
    }
  }

  nonisolated static func readImage(_ data: Data) throws -> String {
    let request = VNDetectBarcodesRequest()
    // Новые версии распознавания не находят код в симуляторе, первая работает и там, и на iPhone.
    request.revision = VNDetectBarcodesRequestRevision1
    request.symbologies = [.qr]
    try VNImageRequestHandler(data: data).perform([request])
    guard let values = request.results, values.count == 1,
      let text = values.first?.payloadStringValue
    else {
      throw BankError("Выберите изображение с одним читаемым QR-кодом.")
    }
    return text
  }
}

struct ReceiveQR: View {
  let profile: Profile
  @State private var input = ""
  var body: some View {
    let amount = LedgerEntry.parseAmount(input)
    let code = PaymentQR(recipient: profile, amount: amount)
    Form {
      Section {
        LabeledContent("Получатель", value: profile.name)
        TextField("Сумма по желанию", text: $input).keyboardType(.decimalPad)
      }
      if input.isEmpty || amount != nil {
        if let image = code.image() {
          Section {
            Image(uiImage: image).interpolation(.none).resizable().scaledToFit()
              .frame(maxWidth: 280).frame(maxWidth: .infinity).accessibilityLabel(
                "QR-код для получения перевода")
            ShareLink(
              item: Image(uiImage: image),
              preview: SharePreview("Мой QR KNFinance", image: Image(uiImage: image))
            ) {
              Label("Поделиться кодом", systemImage: "square.and.arrow.up")
            }
          } footer: {
            Text(
              "Покажите код отправителю. Для перевода между устройствами выберите один демосервер.")
          }
        }
      } else {
        Text("Введите положительную сумму с точностью до двух знаков.")
      }
    }.bankForm().navigationTitle("Мой QR")
  }
}

private struct LiveReader: UIViewControllerRepresentable {
  let found: (String) -> Void
  let failed: (String) -> Void
  func makeCoordinator() -> Coordinator { Coordinator(self) }
  func makeUIViewController(context: Context) -> DataScannerViewController {
    let reader = DataScannerViewController(
      recognizedDataTypes: [.barcode(symbologies: [.qr])],
      recognizesMultipleItems: false, isGuidanceEnabled: false, isHighlightingEnabled: false)
    reader.delegate = context.coordinator
    do { try reader.startScanning() } catch { Task { failed("Камера сейчас недоступна.") } }
    return reader
  }
  func updateUIViewController(_ reader: DataScannerViewController, context: Context) {
    context.coordinator.owner = self
  }
  static func dismantleUIViewController(
    _ reader: DataScannerViewController, coordinator: Coordinator
  ) { reader.stopScanning() }
  final class Coordinator: NSObject, DataScannerViewControllerDelegate {
    var owner: LiveReader
    init(_ owner: LiveReader) { self.owner = owner }
    func dataScanner(
      _ scanner: DataScannerViewController, didAdd items: [RecognizedItem],
      allItems: [RecognizedItem]
    ) {
      for case .barcode(let code) in items {
        if let text = code.payloadStringValue {
          owner.found(text)
          break
        }
      }
    }
    func dataScanner(
      _ scanner: DataScannerViewController,
      becameUnavailableWithError error: DataScannerViewController.ScanningUnavailable
    ) {
      owner.failed("Сканирование камерой прервано.")
    }
  }
}

struct ScanQR: View {
  let bank: Bank
  let onPayment: (PaymentQR) -> Void
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduce
  @Environment(\.scenePhase) private var phase
  @State private var photo: PhotosPickerItem?
  @State private var accepted = false
  @State private var camera = false
  @State private var message: String?
  @State private var reading = false
  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 18) {
          ZStack {
            LinearGradient(
              colors: [Color(white: 0.16), Color(white: 0.035)], startPoint: .topLeading,
              endPoint: .bottomTrailing)
            if camera && !accepted && phase == .active {
              LiveReader(
                found: accept,
                failed: {
                  camera = false
                  message = $0
                })
            } else {
              Color.white.opacity(0.72)
                .mask(Image("MonogramSoft").resizable().scaledToFit().luminanceToAlpha())
                .frame(width: 86, height: 86)
                .shadow(color: Ink.red.opacity(0.5), radius: 18)
                .accessibilityHidden(true)
            }
            TimelineView(.animation(minimumInterval: 1 / 24, paused: reduce || accepted)) {
              tick in
              let angle =
                reduce
                ? 0
                : tick.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5) * 72
              Circle().trim(from: 0.025, to: 0.88)
                .stroke(
                  AngularGradient(
                    colors: [.white.opacity(0.18), .white, Ink.red], center: .center),
                  style: StrokeStyle(lineWidth: 3, lineCap: .round)
                )
                .rotationEffect(.degrees(angle)).padding(26)
            }.allowsHitTesting(false).accessibilityHidden(true)
          }.aspectRatio(1, contentMode: .fit).frame(maxWidth: 330).clipShape(
            .rect(cornerRadius: Radius.hero))
          Text(camera ? "Наведите камеру на QR получателя" : "Сканируйте код получателя KNFinance")
            .font(.headline).multilineTextAlignment(.center)
          if let message {
            Text(message).foregroundStyle(Ink.secondary).accessibilityIdentifier("qrMessage")
          }
          PhotosPicker(selection: $photo, matching: .images) {
            Label("Выбрать из фото", systemImage: "photo.on.rectangle").primaryAction()
          }
          Button("Считать демо-код") {
            if let data = PaymentQR(recipient: bank.profile.other, amount: 12000).image()?.pngData()
            {
              Task { await decode(data) }
            }
          }.buttonStyle(.bordered)
          if reading { ProgressView("Распознаём код…") }
        }.padding()
      }.navigationTitle("QR-сканер").toolbar {
        ToolbarItem(placement: .cancellationAction) {
          BankBackButton(title: "Закрыть") { dismiss() }
        }
      }
    }
    .task(id: phase) {
      guard phase == .active else { return }
      guard DataScannerViewController.isSupported else {
        message = "На этом устройстве доступны фото и демо-код."
        return
      }
      let granted = await AVCaptureDevice.requestAccess(for: .video)
      camera = granted && DataScannerViewController.isAvailable
      if !camera {
        message =
          granted
          ? "Камера недоступна. Выберите фото."
          : "Доступ к камере выключен. Можно выбрать фото или разрешить камеру в настройках iPhone."
      }
    }
    .task(id: photo) {
      guard let photo else { return }
      do {
        guard let data = try await photo.loadTransferable(type: Data.self) else {
          throw BankError("Не удалось открыть фото.")
        }
        if !Task.isCancelled { await decode(data) }
      } catch { if !Task.isCancelled { message = "Не удалось прочитать фото." } }
    }
  }
  private func decode(_ data: Data) async {
    guard !reading else { return }
    reading = true
    defer { reading = false }
    do {
      let text = try await Task.detached { try PaymentQR.readImage(data) }.value
      if !Task.isCancelled { accept(text) }
    } catch { if !Task.isCancelled { message = error.localizedDescription } }
  }
  private func accept(_ text: String) {
    guard !accepted else { return }
    guard bank.ready && bank.pending == nil && !bank.sending else {
      message = "Дождитесь обновления счёта."
      return
    }
    do {
      let draft = try PaymentQR(reading: text, sender: bank.profile)
      accepted = true
      onPayment(draft)
      message = nil
    } catch { message = error.localizedDescription }
  }
}
