import SwiftUI

/// Fake full card number, CVV and expiry. The number is revealed on tap.
struct CardDetailsSheet: View {
    let card: Card
    @State private var revealed = false

    /// Stable fake number built from the card id and last4 (not a real number).
    private var fullNumber: String {
        let digits = card.id.uuidString.unicodeScalars
            .compactMap { Int(String($0), radix: 16) }
            .map { String($0 % 10) }
            .joined()
        let head = String(digits.prefix(12))
        let all = head + card.last4
        return stride(from: 0, to: 16, by: 4).map { i -> String in
            let start = all.index(all.startIndex, offsetBy: i)
            return String(all[start..<all.index(start, offsetBy: 4)])
        }.joined(separator: " ")
    }

    private var cvv: String {
        let sum = card.last4.compactMap { $0.wholeNumberValue }.reduce(0, +)
        return String(format: "%03d", (sum * 37 + 101) % 1000)
    }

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
