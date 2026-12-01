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
    /// Debug/screenshots: `-startCard 1` opens on the second card.
    @State private var selection = UserDefaults.standard.integer(forKey: "startCard")
    @State private var showDetails = false
    @State private var showLimit = false
    @State private var paying = false
    #if DEBUG
    private static var autoPaid = false
    #endif
    /// Lower part: recent payments or the list of cards (switcher variant C, 2026-11-30).
    @State private var lower: Lower = .payments
    enum Lower: Hashable { case payments, cards }
    /// Cards arrive tilted like on Home and stand up when the tab opens (2026-11-30).
    @State private var upright = false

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
                NoirSpotlight(lifted: selectedCard?.isVirtual == true)

                ScrollView {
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
                                  selection: $selection, upright: upright)
                        CardControls(card: card, save: save,
                                     showDetails: { showDetails = true },
                                     showLimit: { showLimit = true },
                                     addCard: addVirtualCard,
                                     pay: { paying = true })
                            .padding(.top, 14)
                            .opacity(upright ? 1 : 0)
                            .offset(y: upright ? 0 : 24)

                        NoirSegment(options: [(Lower.payments, "Плащания"), (.cards, "Моите карти")],
                                    selection: $lower)
                            .padding(.horizontal, NoirLayout.screenMargin)
                            .padding(.top, 22)

                        Group {
                            switch lower {
                            case .payments: paymentsList
                            case .cards: cardsList
                            }
                        }
                        .padding(.horizontal, NoirLayout.screenMargin)
                        .padding(.top, 12)
                    } else {
                        Text("Още нямаш карти")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textSecondary)
                            .padding(.top, 60)
                        UnderlineAction(title: "+ Нова карта", isPrimary: true, action: addVirtualCard)
                    }
                }
                .padding(.bottom, 110)   // floating tab bar
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onAppear {
                upright = false
                withAnimation(.spring(response: 0.7, dampingFraction: 0.72).delay(0.05)) { upright = true }
            }
            .onDisappear { upright = false }
            #if DEBUG
            .task {
                // Screenshots only: `-autoPay YES` opens the payment once per launch.
                if UserDefaults.standard.bool(forKey: "autoPay") && !Self.autoPaid {
                    Self.autoPaid = true
                    paying = true
                }
            }
            #endif
            .fullScreenCover(isPresented: $paying) {
                if let card = selectedCard {
                    PaymentView(card: card, holder: CardNumber.holderName(userName))
                }
            }
            .sheet(isPresented: $showDetails) {
                if let card = selectedCard {
                    CardDetailsSheet(card: card, onDelete: { delete(card) })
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

    @ViewBuilder
    private var paymentsList: some View {
        if recent.isEmpty {
            Text("Още няма плащания")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(recent) { row($0) }
            }
        }
    }

    private var cardsList: some View {
        VStack(spacing: 0) {
            ForEach(Array(cards.enumerated()), id: \.element.id) { index, card in
                Button {
                    selection = index
                } label: {
                    HStack(spacing: 12) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .fill(card.isVirtual
                                  ? AnyShapeStyle(LinearGradient(colors: [Color(white: 0.16), Color(white: 0.06)],
                                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                                  : AnyShapeStyle(LinearGradient(colors: [Color(white: 0.93), Color(white: 0.7)],
                                                                 startPoint: .topLeading, endPoint: .bottomTrailing)))
                            .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color(white: 0.7), lineWidth: card.isVirtual ? 0.8 : 0))
                            .frame(width: 44, height: 28)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(card.name)
                                .font(NoirFont.body.weight(.semibold))
                                .foregroundStyle(NoirColor.textPrimary)
                            Text("•• \(card.last4)\(card.isFrozen ? " · замразена" : "")")
                                .font(NoirFont.label)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                        Spacer()
                        if index == min(selection, cards.count - 1) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(NoirColor.textPrimary)
                        }
                    }
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().overlay(NoirColor.divider)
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

    private func delete(_ card: Card) {
        showDetails = false
        selection = 0
        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            modelContext.delete(card)
            save()
        }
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
