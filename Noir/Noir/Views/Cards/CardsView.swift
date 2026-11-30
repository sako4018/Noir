import SwiftUI
import SwiftData

struct CardsView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Card.name) private var cards: [Card]
    @State private var selectedID: UUID?
    @State private var showDetails = false

    private var selectedCard: Card? {
        cards.first { $0.id == selectedID } ?? cards.first
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirColor.background.ignoresSafeArea()
                BackgroundLines().ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 20) {
                        if cards.isEmpty {
                            Text("Още нямаш карти")
                                .font(NoirFont.body)
                                .foregroundStyle(NoirColor.textSecondary)
                                .padding(.top, 60)
                        } else {
                            TabView(selection: Binding(
                                get: { selectedCard?.id ?? UUID() },
                                set: { selectedID = $0 }
                            )) {
                                ForEach(cards) { card in
                                    CardFaceView(card: card)
                                        .padding(.horizontal, NoirLayout.screenMargin)
                                        .tag(card.id)
                                }
                            }
                            .tabViewStyle(.page(indexDisplayMode: .always))
                            .frame(height: (UIScreen.main.bounds.width - 40) / PlatinumCard.aspect + 50)

                            if let card = selectedCard {
                                CardControls(card: card, save: save) { showDetails = true }
                                    .padding(.horizontal, NoirLayout.screenMargin)
                            }
                        }
                        PrimaryButton(title: "Нова виртуална карта", action: addVirtualCard)
                            .padding(.horizontal, NoirLayout.screenMargin)
                    }
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Карти")
            .sheet(isPresented: $showDetails) {
                if let card = selectedCard {
                    CardDetailsSheet(card: card)
                        .presentationDetents([.medium])
                        .presentationBackground(NoirColor.sheet)
                        .presentationCornerRadius(NoirLayout.sheetRadius)
                }
            }
        }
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
        selectedID = card.id
    }
}

#Preview {
    CardsView()
        .modelContainer(for: Card.self, inMemory: true)
}
