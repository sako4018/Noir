import SwiftUI

/// One bank card in the pager.
struct CardFaceView: View {
    let card: Card

    var body: some View {
        ZStack {
            VStack(alignment: .leading) {
                HStack {
                    Text("NOIR")
                        .font(NoirFont.body.weight(.bold))
                        .tracking(2)
                    Spacer()
                    Text(card.isVirtual ? "Виртуална" : "Метална")
                        .font(NoirFont.label)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.black.opacity(0.35), in: Capsule())
                }
                Spacer()
                Text(card.name)
                    .font(NoirFont.secondary)
                Text("•••• \(card.last4)")
                    .font(NoirFont.section)
                    .monospacedDigit()
                Text(card.expiry)
                    .font(NoirFont.secondary)
                    .monospacedDigit()
            }
            .foregroundStyle(.white)
            .padding(22)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)

            if card.isFrozen {
                Color.black.opacity(0.55)
                Image(systemName: "snowflake")
                    .font(.system(size: 56, weight: .light))
                    .foregroundStyle(.white)
            }
        }
        .frame(height: 200)
        .background(NoirCardBackground())
        .clipShape(RoundedRectangle(cornerRadius: NoirLayout.cardRadius))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(card.name), \(card.isVirtual ? "виртуална" : "метална"), завършваща на \(card.last4)\(card.isFrozen ? ", замразена" : "")")
    }
}
