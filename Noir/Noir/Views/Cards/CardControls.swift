import SwiftUI

/// Freeze toggle, monthly limit and details button for the selected card.
struct CardControls: View {
    @Bindable var card: Card
    let save: () -> Void
    let showDetails: () -> Void

    private var progress: Double {
        guard card.monthlyLimit > 0 else { return 0 }
        return min(card.spentThisMonth / card.monthlyLimit, 1)
    }

    var body: some View {
        VStack(spacing: 16) {
            SurfaceCard {
                Toggle(isOn: $card.isFrozen) {
                    Label("Замрази", systemImage: "snowflake")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                }
                .tint(NoirColor.accent)
                .onChange(of: card.isFrozen) { _, _ in save() }
            }

            SurfaceCard {
                HStack {
                    Text("Месечен лимит")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Spacer()
                    Text(MoneyFormat.amount(card.monthlyLimit))
                        .font(NoirFont.body)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textPrimary)
                }
                Slider(value: $card.monthlyLimit, in: 100...10000, step: 50) { editing in
                    if !editing { save() }
                }
                .tint(NoirColor.accent)
                .accessibilityLabel("Месечен лимит")

                ProgressView(value: progress)
                    .tint(progress >= 1 ? NoirColor.loss : NoirColor.accent)
                Text("Похарчено \(MoneyFormat.amount(card.spentThisMonth)) от \(MoneyFormat.amount(card.monthlyLimit))")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }

            SecondaryButton(title: "Детайли на картата", action: showDetails)
        }
    }
}
