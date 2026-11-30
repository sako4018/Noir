import Foundation
import LocalAuthentication

/// Showing hidden amounts needs Face ID (approved 2026-11-30). Hiding never does.
enum PrivacyLock {
    /// Asks for Face ID (falls back to the phone passcode). Returns true if the user may see
    /// the amounts. A phone with no Face ID and no passcode has nothing to check, so it is allowed.
    @MainActor
    static func authenticate() async -> Bool {
        let context = LAContext()
        context.localizedCancelTitle = "Отказ"
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return (error as? LAError)?.code == .passcodeNotSet
        }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication,
                                                    localizedReason: "Покажи сумите в Noir")
        } catch {
            return false
        }
    }
}
