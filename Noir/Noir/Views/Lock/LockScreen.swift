import SwiftUI

/// Lock screen, variant C "Face ID първо" (approved 2026-11-30): the silk ribbon, a big N and
/// one metal "Отключи" button. The PIN keypad appears only if Face ID is off or fails.
struct LockScreen: View {
    let onUnlock: () -> Void
    @AppStorage(AppLock.faceIDKey) private var faceIDLogin = true
    @State private var showPin = false
    @State private var forgotAsked = false
    @State private var appeared = false

    private var canUseFaceID: Bool { faceIDLogin && AppLock.biometryAvailable }

    var body: some View {
        ZStack {
            NoirSpotlight()

            VStack(spacing: 0) {
                // Logo in the upper third, so the system Face ID window (in the middle of the
                // screen) does not cover it (2026-12-01).
                NoirBrandBlock(markWidth: showPin ? 110 : 190, showsTagline: !showPin)
                    .padding(.top, showPin ? 40 : 90)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                Spacer(minLength: 0)

                if showPin {
                    PinPad(title: "Въведи ПИН",
                           onBiometry: canUseFaceID ? { tryFaceID() } : nil) { pin in
                        guard AppLock.check(pin) else { return false }
                        onUnlock()
                        return true
                    }
                    Button("Забравен ПИН?") { forgotAsked = true }
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                        .frame(minHeight: 44)
                        .padding(.top, 10)
                        .padding(.bottom, 20)
                } else {
                    Button(action: tryFaceID) {
                        HStack(spacing: 10) {
                            Image(systemName: "faceid")
                            Text("Отключи")
                        }
                        .font(NoirFont.body.weight(.semibold))
                        .foregroundStyle(Color(red: 0.09, green: 0.09, blue: 0.1))
                        .frame(maxWidth: .infinity, minHeight: NoirLayout.buttonHeight)
                        .background(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.64)],
                                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                                    in: Capsule())
                    }
                    .padding(.horizontal, 30)
                    Button("Влез с ПИН") { withAnimation(.snappy) { showPin = true } }
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                        .frame(minHeight: 44)
                        .padding(.top, 8)
                        .padding(.bottom, 60)
                }
            }
        }
        .task {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
            guard canUseFaceID else { showPin = true; return }
            // Let the logo be seen for a moment before the system Face ID window appears.
            try? await Task.sleep(for: .milliseconds(900))
            tryFaceID()
        }
        .confirmationDialog("Забравен ПИН", isPresented: $forgotAsked, titleVisibility: .visible) {
            Button("Потвърди с кода на телефона") {
                Task {
                    // The phone's own passcode proves it is the owner; then a new PIN is created.
                    if await PrivacyLock.authenticate() { AppLock.clear() }
                }
            }
            Button("Отказ", role: .cancel) {}
        } message: {
            Text("Потвърди, че телефонът е твой, и си създай нов ПИН.")
        }
    }

    private func tryFaceID() {
        guard canUseFaceID else { withAnimation(.snappy) { showPin = true }; return }
        Task {
            switch await AppLock.unlockWithBiometrics() {
            case .success: onUnlock()
            case .wantsPIN: withAnimation(.snappy) { showPin = true }
            case .interrupted: break
            }
        }
    }
}

#Preview {
    LockScreen(onUnlock: {})
}
