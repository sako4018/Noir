import SwiftUI

/// One bank card in the pager: the approved Noir Platinum design.
struct CardFaceView: View {
    let card: Card
    @AppStorage("userName") private var userName = "Потребител"

    var body: some View {
        PlatinumCard(number: CardNumber.full(for: card),
                     holder: CardNumber.holderName(userName),
                     expiry: card.expiry,
                     tier: card.isVirtual ? "VIRTUAL" : "PLATINUM",
                     isFrozen: card.isFrozen)
            .padding(.horizontal, 2)
    }
}
