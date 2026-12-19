import Foundation
import SwiftUI
import UIKit
import Vision
import VisionKit

/// Оплата по QR-коду. Распознаёт коды формата `knpay://pay?provider=...&account=...&amount=...`
/// или номер карты/телефона для перевода.
struct QRPaymentView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @State private var scannedText: String?
    @State private var manualCode = ""
    @State private var errorMessage: String?

    private var isScannerAvailable: Bool {
        DataScannerViewController.isSupported && DataScannerViewController.isAvailable
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: Theme.Spacing.l) {
                if isScannerAvailable {
                    QRScannerRepresentable { text in
                        guard scannedText == nil else { return }
                        scannedText = text
                        handle(text)
                    }
                    .clipShape(.rect(cornerRadius: Theme.Radius.l))
                    .overlay {
                        RoundedRectangle(cornerRadius: Theme.Radius.m)
                            .stroke(.white, style: StrokeStyle(lineWidth: 4, dash: [40, 20]))
                            .frame(width: 220, height: 220)
                    }
                } else {
                    ContentUnavailableView(
                        "Камера недоступна",
                        systemImage: "qrcode.viewfinder",
                        description: Text("Сканер QR работает на iPhone с камерой. Введите данные QR-кода вручную.")
                    )
                }

                VStack(alignment: .leading, spacing: Theme.Spacing.s) {
                    Text("Или введите код вручную").font(.subheadline).foregroundStyle(.secondary)
                    HStack {
                        TextField("knpay://pay?provider=tcell&account=931234567&amount=50", text: $manualCode)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .font(.footnote.monospaced())
                        Button("Готово") { handle(manualCode) }
                            .buttonStyle(.glassProminent)
                            .disabled(manualCode.isEmpty)
                    }
                    .glassCard(padding: Theme.Spacing.s)
                    if let errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(Theme.danger)
                    }
                }
            }
            .padding(Theme.Spacing.m)
            .navigationTitle("Оплата по QR")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Закрыть", systemImage: "xmark") { dismiss() }
                }
            }
        }
    }

    private func handle(_ text: String) {
        guard let action = QRCodeParser.parse(text) else {
            errorMessage = "Не удалось распознать QR-код"
            scannedText = nil
            return
        }
        // Закрываем сканер и открываем нужную форму.
        dismiss()
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(450))
            switch action {
            case .payment(let providerID):
                router.present(.payment(providerID: providerID, templateID: nil))
            case .transfer(let preset):
                router.present(.transfer(preset))
            }
        }
    }
}

/// Разбор содержимого QR-кода.
nonisolated enum QRCodeParser {
    nonisolated enum Action: Equatable {
        case payment(providerID: String)
        case transfer(TransferPreset)
    }

    static func parse(_ text: String) -> Action? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let components = URLComponents(string: trimmed), components.scheme == "knpay" {
            let items = Dictionary(
                (components.queryItems ?? []).map { ($0.name, $0.value ?? "") },
                uniquingKeysWith: { first, _ in first }
            )
            if components.host == "pay", let provider = items["provider"], !provider.isEmpty {
                return .payment(providerID: provider)
            }
            if components.host == "transfer" {
                var preset = TransferPreset()
                if let card = items["card"], Validators.isValidCardNumber(card) {
                    preset.mode = .card
                    preset.cardNumber = card
                }
                preset.amount = items["amount"].flatMap(AmountParser.parse)
                return .transfer(preset)
            }
            return nil
        }
        if Validators.isValidCardNumber(trimmed) {
            return .transfer(TransferPreset(mode: .card, cardNumber: CardNumberFormatter.digits(trimmed)))
        }
        return nil
    }
}

/// Обёртка над `DataScannerViewController` для распознавания QR-кодов.
struct QRScannerRepresentable: UIViewControllerRepresentable {
    let onScan: (String) -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let controller = DataScannerViewController(
            recognizedDataTypes: [.barcode(symbologies: [.qr])],
            qualityLevel: .balanced,
            recognizesMultipleItems: false,
            isHighFrameRateTrackingEnabled: false,
            isHighlightingEnabled: true
        )
        controller.delegate = context.coordinator
        try? controller.startScanning()
        return controller
    }

    func updateUIViewController(_ controller: DataScannerViewController, context: Context) {}

    static func dismantleUIViewController(_ controller: DataScannerViewController, coordinator: Coordinator) {
        controller.stopScanning()
    }

    func makeCoordinator() -> Coordinator { Coordinator(onScan: onScan) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onScan: (String) -> Void

        init(onScan: @escaping (String) -> Void) {
            self.onScan = onScan
        }

        func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in addedItems {
                if case .barcode(let barcode) = item, let value = barcode.payloadStringValue {
                    onScan(value)
                    return
                }
            }
        }
    }
}
