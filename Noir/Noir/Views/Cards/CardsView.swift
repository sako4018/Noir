import SwiftUI
import SwiftData

/// Cards, direction C "Предмет": the chosen card lies big on the table, limit as a thin number,
/// text actions, and the latest spending in a pull-up drawer.
struct CardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.name) private var allCards: [Card]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @AppStorage("userName") private var userName = "Потребител"
    @AppStorage("hideBalances") private var hideBalances = false
    @State private var selection = 0
    @State private var showDetails = false
    @State private var showLimit = false

    /// Metal card first, then the rest (same order as Home).
    private var cards: [Card] {
        allCards.sorted { !$0.isVirtual && $1.isVirtual }
    }

    private var selectedCard: Card? {
        cards.isEmpty ? nil : cards[min(selection, cards.count - 1)]
    }

    /// Transactions are not linked to cards, so this shows the latest spending overall.
    private var recent: [Transaction] {
        Array(transactions.filter { $0.amount < 0 }.prefix(12))
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirSpotlight()

                VStack(spacing: 0) {
                    Text("Карти")
                        .font(NoirFont.screenTitle)
                        .foregroundStyle(NoirColor.textPrimary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, NoirLayout.screenMargin)
                        .padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)

                    if let card = selectedCard {
                        CardStack(cards: cards, holder: CardNumber.holderName(userName),
                                  selection: $selection)
                        CardControls(card: card, save: save,
                                     showDetails: { showDetails = true },
                                     showLimit: { showLimit = true },
                                     addCard: addVirtualCard)
                            .padding(.top, 14)
                    } else {
                        Text("Още нямаш карти")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textSecondary)
                            .padding(.top, 60)
                        UnderlineAction(title: "+ Нова карта", isPrimary: true, action: addVirtualCard)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.bottom, 150)

                NoirDrawer(closedHeight: 150) {
                    CapsCaption(text: "ПОСЛЕДНО С ТАЗИ КАРТА")
                        .padding(.bottom, 4)
                } content: { _ in
                    if recent.isEmpty {
                        Text("Още няма плащания")
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .padding(.top, 8)
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(recent) { row($0) }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showDetails) {
                if let card = selectedCard {
                    CardDetailsSheet(card: card)
                        .presentationDetents([.medium])
                        .presentationBackground(NoirColor.sheet)
                        .presentationCornerRadius(NoirLayout.sheetRadius)
                }
            }
            .sheet(isPresented: $showLimit) {
                if let card = selectedCard {
                    CardLimitSheet(card: card, save: save)
                        .presentationDetents([.height(260)])
                        .presentationBackground(NoirColor.sheet)
                        .presentationCornerRadius(NoirLayout.sheetRadius)
                }
            }
        }
    }

    private func row(_ t: Transaction) -> some View {
        HStack(spacing: 12) {
            MetalMonogram(letter: t.title)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.title)
                    .font(NoirFont.body.weight(.semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                Text(t.date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(Locale(identifier: "bg_BG"))))
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            Spacer()
            Text(MoneyFormat.privacy(MoneyFormat.amount(t.amount, currency: t.currency), hidden: hideBalances))
                .font(NoirFont.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .combine)
    }

    private func save() {
        try? modelContext.save()
    }

    private func addVirtualCard() {
        let last4 = String(format: "%04d", Int.random(in: 0...9999))
        let year = Calendar.current.component(.year, from: .now) + 4
        let expiry = String(format: "%02d/%02d", Int.random(in: 1...12), year % 100)
        let card = Card(name: "Виртуална карта", last4: last4, expiry: expiry,
                        isVirtual: true, monthlyLimit: 1000)
        modelContext.insert(card)
        save()
    }
}

#Preview {
    CardsView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
