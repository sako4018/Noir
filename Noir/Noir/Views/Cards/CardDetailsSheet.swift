import SwiftUI

/// Fake full card number, CVV and expiry. The number is revealed on tap.
struct CardDetailsSheet: View {
    let card: Card
    @State private var revealed = false

    private var fullNumber: String { CardNumber.full(for: card) }
    private var cvv: String { CardNumber.cvv(for: card) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SheetHeader(title: "Детайли на картата", subtitle: card.name)

            Button { revealed.toggle() } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Номер на картата")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                    Text(revealed ? fullNumber : "•••• •••• •••• \(card.last4)")
                        .font(NoirFont.section)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textPrimary)
                    Text(revealed ? "Докосни, за да скриеш" : "Докосни, за да покажеш")
                        .font(NoirFont.label)
                        .foregroundStyle(NoirColor.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            }
            .buttonStyle(.plain)

            HStack(spacing: 12) {
                detailTile(title: "Валидна до", value: card.expiry)
                detailTile(title: "CVV", value: revealed ? cvv : "•••")
            }
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
    }

    private func detailTile(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            Text(value)
                .font(NoirFont.section)
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
    }
}
