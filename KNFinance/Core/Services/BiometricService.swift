import Foundation
import LocalAuthentication

/// Обёртка над Face ID / Touch ID / Optic ID.
final class BiometricService {
    enum Kind {
        case none
        case faceID
        case touchID
        case opticID

        var title: String {
            switch self {
            case .none: "Биометрия"
            case .faceID: "Face ID"
            case .touchID: "Touch ID"
            case .opticID: "Optic ID"
            }
        }

        var systemImage: String {
            switch self {
            case .none: "lock"
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .opticID: "opticid"
            }
        }
    }

    init() {}

    var availableKind: Kind {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return .none }
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        case .opticID: return .opticID
        default: return .none
        }
    }

    var isAvailable: Bool { availableKind != .none }

    /// Запрашивает биометрию. Возвращает `true` при успехе.
    func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Ввести PIN"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else { return false }
        return await withCheckedContinuation { continuation in
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { @Sendable success, _ in
                continuation.resume(returning: success)
            }
        }
    }
}
