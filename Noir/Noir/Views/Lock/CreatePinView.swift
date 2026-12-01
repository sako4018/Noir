import SwiftUI

/// First launch (after the money is entered) or "Смени ПИН": create a PIN, repeat it,
/// then offer Face ID.
struct CreatePinView: View {
    /// Ask about Face ID at the end (first launch only).
    var askFaceID = true
    let onFinish: () -> Void

    @AppStorage(AppLock.faceIDKey) private var faceIDLogin = true
    @State private var step: Step = .create
    @State private var first = ""

    enum Step { case create, repeatPin, faceID }

    var body: some View {
        ZStack {
            NoirSpotlight(.quiet)
            VStack(spacing: 0) {
                NoirBrandBlock(markWidth: 110)
                    .padding(.top, 50)
                Spacer(minLength: 0)
                switch step {
                case .create:
                    PinPad(title: "Създай ПИН",
                           subtitle: "6 цифри — с тях влизаш, ако \(AppLock.biometryName) не стане") { pin in
                        first = pin
                        withAnimation(.snappy) { step = .repeatPin }
                        return true
                    }
                    .id("create")
                case .repeatPin:
                    PinPad(title: "Повтори ПИН", subtitle: "Въведи същите 6 цифри още веднъж") { pin in
                        guard pin == first else { return false }
                        AppLock.setPIN(pin)
                        if askFaceID && AppLock.biometryAvailable {
                            withAnimation(.snappy) { step = .faceID }
                        } else {
                            onFinish()
                        }
                        return true
                    }
                    .id("repeat")
                    Button("Започни наново") { withAnimation(.snappy) { step = .create } }
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                        .frame(minHeight: 44)
                        .padding(.top, 8)
                case .faceID:
                    faceIDStep
                }
                Spacer(minLength: 0)
            }
            .padding(.bottom, 30)
        }
    }

    private var faceIDStep: some View {
        VStack(spacing: 14) {
            Image(systemName: "faceid")
                .font(.system(size: 54, weight: .thin))
                .foregroundStyle(NoirColor.textPrimary)
            Text("Влизай с \(AppLock.biometryName)?")
                .font(NoirFont.section)
                .foregroundStyle(NoirColor.textPrimary)
            Text("Приложението ще се отключва само с поглед. ПИН-ът остава резервен.")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button {
                faceIDLogin = true
                onFinish()
            } label: {
                Text("Включи \(AppLock.biometryName)")
                    .font(NoirFont.body.weight(.semibold))
                    .foregroundStyle(Color(red: 0.09, green: 0.09, blue: 0.1))
                    .frame(maxWidth: .infinity, minHeight: NoirLayout.buttonHeight)
                    .background(LinearGradient(colors: [Color(white: 0.95), Color(white: 0.64)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing),
                                in: Capsule())
            }
            .padding(.horizontal, 30)
            .padding(.top, 16)
            Button("Не сега") {
                faceIDLogin = false
                onFinish()
            }
            .font(NoirFont.secondary)
            .foregroundStyle(NoirColor.textSecondary)
            .frame(minHeight: 44)
        }
    }
}

#Preview {
    CreatePinView(onFinish: {})
}
