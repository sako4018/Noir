import Foundation
import LocalAuthentication
import Security
import CryptoKit

/// Login like a real bank app (approved 2026-11-30): a 6-digit PIN kept on the phone
/// (only its hash, in the Keychain) plus optional Face ID. Nothing goes to a server.
enum AppLock {
    static let pinLength = 6
    private static let account = "noir.pin"

    /// Mirrors "a PIN exists" for SwiftUI (`@AppStorage("pinSet")`).
    static let pinSetKey = "pinSet"
    /// User setting: try Face ID first (`@AppStorage("faceIDLogin")`).
    static let faceIDKey = "faceIDLogin"

    private static func hash(_ pin: String) -> Data {
        Data(SHA256.hash(data: Data("noir-pin:\(pin)".utf8)))
    }

    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.sako4018.Noir",
         kSecAttrAccount as String: account]
    }

    static func setPIN(_ pin: String) {
        SecItemDelete(baseQuery as CFDictionary)
        var query = baseQuery
        query[kSecValueData as String] = hash(pin)
        query[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        SecItemAdd(query as CFDictionary, nil)
        UserDefaults.standard.set(true, forKey: pinSetKey)
    }

    static func check(_ pin: String) -> Bool {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let stored = result as? Data else { return false }
        return stored == hash(pin)
    }

    /// Removes the PIN (forgotten PIN, "Започни отначало").
    static func clear() {
        SecItemDelete(baseQuery as CFDictionary)
        UserDefaults.standard.set(false, forKey: pinSetKey)
    }

    /// Face ID / Touch ID is set up on this phone.
    static var biometryAvailable: Bool {
        LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
    }

    static var biometryName: String {
        let context = LAContext()
        _ = context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil)
        return context.biometryType == .touchID ? "Touch ID" : "Face ID"
    }

    enum BiometryResult { case success, wantsPIN, interrupted }

    /// Face ID only (the app's own PIN is the fallback, not the phone passcode).
    /// `interrupted` = the system stopped it (app not active yet etc.), so stay on the screen.
    @MainActor
    static func unlockWithBiometrics() async -> BiometryResult {
        let context = LAContext()
        context.localizedCancelTitle = "Влез с ПИН"
        context.localizedFallbackTitle = ""
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: nil) else { return .wantsPIN }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                                                    localizedReason: "Влез в Noir") ? .success : .wantsPIN
        } catch let error as LAError {
            switch error.code {
            case .systemCancel, .appCancel, .notInteractive: return .interrupted
            default: return .wantsPIN
            }
        } catch {
            return .wantsPIN
        }
    }
}
