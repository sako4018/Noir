import SwiftUI

/// Fake full card number, CVV and expiry. The number is revealed on tap.
struct CardDetailsSheet: View {
    let card: Card
    /// Deletes the card (only virtual cards can be deleted; the metal one is the account card).
    var onDelete: (() -> Void)? = nil
    @State private var revealed = false
    @State private var confirmDelete = false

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

            if card.isVirtual, onDelete != nil {
                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("Изтрий картата", systemImage: "trash")
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.loss)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.plain)
                .confirmationDialog("Да изтрия ли „\(card.name)“ (\(card.last4))?",
                                    isPresented: $confirmDelete, titleVisibility: .visible) {
                    Button("Изтрий", role: .destructive) { onDelete?() }
                    Button("Отказ", role: .cancel) {}
                }
            }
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
