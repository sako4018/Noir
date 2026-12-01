import SwiftUI

/// Six dots and a keypad of metal circles. Calls `onComplete` when 6 digits are entered;
/// returning false shakes the dots and clears them.
struct PinPad: View {
    let title: String
    var subtitle: String? = nil
    /// Shows the Face ID key in the bottom-left corner.
    var onBiometry: (() -> Void)? = nil
    let onComplete: (String) -> Bool

    @State private var pin = ""
    @State private var shake: CGFloat = 0
    @State private var errors = 0

    var body: some View {
        VStack(spacing: 0) {
            CapsCaption(text: title)
            if let subtitle {
                Text(subtitle)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
            }
            HStack(spacing: 16) {
                ForEach(0..<AppLock.pinLength, id: \.self) { i in
                    Circle()
                        .strokeBorder(NoirColor.textSecondary, lineWidth: 1.2)
                        .background(Circle().fill(i < pin.count ? NoirColor.textPrimary : .clear))
                        .frame(width: 12, height: 12)
                }
            }
            .padding(.top, 18)
            .modifier(Shake(amount: shake))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Въведени \(pin.count) от \(AppLock.pinLength) цифри")

            LazyVGrid(columns: Array(repeating: GridItem(.fixed(76), spacing: 22), count: 3), spacing: 16) {
                ForEach(1...9, id: \.self) { n in key("\(n)") }
                if let onBiometry {
                    Button(action: onBiometry) {
                        Image(systemName: "faceid").font(.system(size: 28, weight: .light))
                            .frame(width: 72, height: 72)
                    }
                    .foregroundStyle(NoirColor.textPrimary)
                    .accessibilityLabel(AppLock.biometryName)
                } else {
                    Color.clear.frame(width: 72, height: 72)
                }
                key("0")
                Button {
                    if !pin.isEmpty { pin.removeLast() }
                } label: {
                    Image(systemName: "delete.left").font(.system(size: 22, weight: .light))
                        .frame(width: 72, height: 72)
                }
                .foregroundStyle(NoirColor.textPrimary)
                .accessibilityLabel("Изтрий цифра")
            }
            .padding(.top, 30)
        }
        .sensoryFeedback(.error, trigger: errors)
    }

    private func key(_ digit: String) -> some View {
        Button {
            guard pin.count < AppLock.pinLength else { return }
            pin += digit
            if pin.count == AppLock.pinLength { finish() }
        } label: {
            Text(digit)
                .font(.custom(NoirFont.family, size: 30).weight(.light))
                .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.13))
                .frame(width: 72, height: 72)
                .background(
                    LinearGradient(stops: [.init(color: Color(white: 0.92), location: 0),
                                           .init(color: Color(white: 0.78), location: 0.55),
                                           .init(color: Color(white: 0.64), location: 1)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle())
                .overlay(Circle().strokeBorder(.white.opacity(0.5), lineWidth: 0.6))
        }
        .buttonStyle(PressScale())
        .sensoryFeedback(.selection, trigger: pin)
    }

    private func finish() {
        let entered = pin
        // Let the last dot fill before checking.
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            if onComplete(entered) {
                pin = ""
            } else {
                errors += 1
                withAnimation(.linear(duration: 0.4)) { shake += 1 }
                pin = ""
            }
        }
    }
}

private struct PressScale: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .brightness(configuration.isPressed ? 0.08 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Side-to-side shake for a wrong PIN.
private struct Shake: GeometryEffect {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(amount * .pi * 6), y: 0))
    }
}
