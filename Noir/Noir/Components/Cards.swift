import SwiftUI

/// The dark card with the blue glow (approved direction D, calmer version).
struct BalanceCard: View {
    let title: String
    let amount: Double
    var currency: String = "EUR"
    var footnote: String? = nil
    var badge: String = "NOIR"

    var body: some View {
        VStack(alignment: .leading) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(NoirFont.secondary)
                    .foregroundStyle(Color(white: 0.9))
                Text(MoneyFormat.amount(amount, currency: currency))
                    .font(NoirFont.amount)
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                    .contentTransition(.numericText())
            }
            Spacer()
            HStack {
                if let footnote {
                    Text(footnote)
                        .font(NoirFont.secondary)
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.black.opacity(0.35), in: Capsule())
                }
                Spacer()
                Text(badge)
                    .font(NoirFont.body.weight(.bold))
                    .tracking(2)
                    .foregroundStyle(.white)
            }
        }
        .padding(22)
        .frame(height: 214)
        .background(NoirCardBackground())
        .clipShape(RoundedRectangle(cornerRadius: NoirLayout.cardRadius))
        .accessibilityElement(children: .combine)
    }
}

/// Dark navy with a soft blue glow. Same in both themes (it is a "physical" card).
struct NoirCardBackground: View {
    var body: some View {
        ZStack {
            Color(red: 0.04, green: 0.06, blue: 0.10)
            RadialGradient(colors: [Color(red: 0.18, green: 0.42, blue: 1.0), .clear],
                           center: UnitPoint(x: 0.88, y: 0.25), startRadius: 0, endRadius: 200)
            RadialGradient(colors: [Color(red: 0.08, green: 0.19, blue: 0.43), .clear],
                           center: UnitPoint(x: 0.3, y: 1.1), startRadius: 0, endRadius: 220)
        }
    }
}

/// A plain rounded surface for grouping content.
struct SurfaceCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(NoirColor.surface, in: RoundedRectangle(cornerRadius: NoirLayout.cardRadius - 4))
    }
}

#Preview {
    BalanceCard(title: "Общо салдо", amount: 12480.5, footnote: "•••• 4821 · Виртуална")
        .padding()
        .background(.black)
}
