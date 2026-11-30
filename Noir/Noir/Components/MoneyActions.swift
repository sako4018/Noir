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
                .foregroundStyle(NoirColor.textPrimary)
                .frame(width: 46, height: 46)
                .overlay(Circle().strokeBorder(NoirColor.textSecondary.opacity(0.45), lineWidth: 1))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(kind.title)
    }
}
