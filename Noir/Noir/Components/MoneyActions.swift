import SwiftUI

/// Actions under the balance, variant C (approved 2026-11-30): "Изпрати" is a large metal
/// button with a label; Добави, Получи and Обмени are small outlined circles with icons.
struct MoneyActions: View {
    let onSelect: (TransferKind) -> Void

    var body: some View {
        HStack(spacing: 10) {
            circle(.add)
            circle(.receive)
            Button { onSelect(.send) } label: {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.up")
                        .font(.system(size: 15, weight: .semibold))
                    Text(TransferKind.send.title)
                        .font(NoirFont.body.weight(.bold))
                }
                .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.13))
                .padding(.horizontal, 26)
                .frame(height: 50)
                .background(
                    LinearGradient(stops: [
                        .init(color: Color(white: 0.92), location: 0),
                        .init(color: Color(white: 0.78), location: 0.55),
                        .init(color: Color(white: 0.64), location: 1)
                    ], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Capsule())
                .overlay(Capsule().strokeBorder(.white.opacity(0.5), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(TransferKind.send.title)
            circle(.exchange)
        }
    }

    private func circle(_ kind: TransferKind) -> some View {
        Button { onSelect(kind) } label: {
            Image(systemName: kind.symbol)
                .font(.system(size: 17, weight: .regular))
        }
        .buttonStyle(RevealCircleStyle(title: kind.title))
        .accessibilityLabel(kind.title)
    }
}

/// Small circle button: while the finger is down (or the pointer hovers on iPad/Mac) it lights
/// up and its name appears above it (requested 2026-11-30).
struct RevealCircleStyle: ButtonStyle {
    let title: String
    /// false = no name bubble on press (when the name is already written under the circle).
    var showsBubble = true
    @State private var isHovering = false

    func makeBody(configuration: Configuration) -> some View {
        let active = configuration.isPressed || isHovering
        configuration.label
            .foregroundStyle(active ? Color(red: 0.11, green: 0.11, blue: 0.13) : NoirColor.textPrimary)
            .frame(width: 46, height: 46)
            .background {
                Circle()
                    .fill(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.66)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
                    .opacity(active ? 1 : 0)
            }
            .overlay(Circle().strokeBorder(active ? Color.white.opacity(0.6)
                                           : NoirColor.textSecondary.opacity(0.45), lineWidth: 1))
            .shadow(color: .white.opacity(active ? 0.25 : 0), radius: 10)
            .scaleEffect(active ? 1.08 : 1)
            .overlay(alignment: .top) {
                Text(title)
                    .font(NoirFont.label.weight(.semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.ultraThinMaterial, in: Capsule())
                    .fixedSize()
                    .offset(y: -34)
                    .opacity(active && showsBubble ? 1 : 0)
                    .scaleEffect(active ? 1 : 0.8, anchor: .bottom)
                    .allowsHitTesting(false)
            }
            .contentShape(Circle())
            .onHover { isHovering = $0 }
            .animation(.snappy(duration: 0.18), value: active)
            .sensoryFeedback(.selection, trigger: configuration.isPressed) { _, pressed in pressed }
    }
}
