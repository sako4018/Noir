import SwiftUI

/// B1: main action, blue capsule.
struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NoirFont.body.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.accent.opacity(isEnabled ? 1 : 0.4), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

/// Secondary action, neutral capsule.
struct SecondaryButton: View {
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NoirFont.body.weight(.semibold))
                .foregroundStyle(NoirColor.textPrimary)
                .frame(maxWidth: .infinity)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// Round quick-action button used on Home (Добави, Получи, Изпрати, Обмени).
struct QuickActionButton: View {
    let title: String
    let systemImage: String
    var isPrimary: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.system(size: 22, weight: .medium))
                    .foregroundStyle(isPrimary ? .white : NoirColor.textPrimary)
                    .frame(width: 64, height: 64)
                    .background(isPrimary ? NoirColor.accent : NoirColor.tile, in: Circle())
                Text(title)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textPrimary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }
}

#Preview {
    VStack(spacing: 16) {
        PrimaryButton(title: "Изпрати") {}
        SecondaryButton(title: "Отказ") {}
        HStack {
            QuickActionButton(title: "Добави", systemImage: "plus") {}
            QuickActionButton(title: "Изпрати", systemImage: "paperplane", isPrimary: true) {}
        }
    }
    .padding()
    .background(NoirColor.background)
}
