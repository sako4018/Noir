import SwiftUI
import SwiftData

/// Home, direction C "Предмет" (approved 2026-11-30): a pile of real-looking cards that move
/// with the phone, the total balance, text actions, and movements in a pull-up drawer.
struct HomeView: View {
    @Query private var accounts: [Account]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var cards: [Card]
    @AppStorage("userName") private var userName = "Потребител"

    @State private var sheetKind: TransferKind?

    /// Sum of all accounts, converted to EUR.
    private var totalEUR: Double {
        accounts.reduce(0) { $0 + $1.balance * BankService.rate(from: $1.currency, to: "EUR") }
    }

    /// Metal card first, then the rest.
    private var orderedCards: [Card] {
        cards.sorted { !$0.isVirtual && $1.isVirtual }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                RadialGradient(colors: [NoirColor.surface, NoirColor.background],
                               center: UnitPoint(x: 0.5, y: 0.18), startRadius: 0, endRadius: 420)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    if !orderedCards.isEmpty {
                        CardStack(cards: orderedCards, holder: CardNumber.holderName(userName))
                    }

                    VStack(spacing: 2) {
                        Text("ОБЩО САЛДО")
                            .font(NoirFont.label)
                            .tracking(2.4)
                            .foregroundStyle(NoirColor.textSecondary)
                        Text(MoneyFormat.amount(totalEUR))
                            .font(.custom(NoirFont.family, size: 44, relativeTo: .largeTitle).weight(.light))
                            .monospacedDigit()
                            .foregroundStyle(NoirColor.textPrimary)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(.top, 18)
                    .accessibilityElement(children: .combine)

                    HStack(spacing: 22) {
                        ForEach(TransferKind.allCases) { kind in
                            Button(kind.title) { sheetKind = kind }
                                .font(NoirFont.secondary.weight(.semibold))
                                .foregroundStyle(kind == .send ? NoirColor.accent : NoirColor.textPrimary)
                                .padding(.bottom, 4)
                                .overlay(alignment: .bottom) {
                                    Rectangle()
                                        .fill(kind == .send ? NoirColor.accent : NoirColor.textSecondary.opacity(0.5))
                                        .frame(height: 1)
                                }
                                .frame(minHeight: 44)
                        }
                    }
                    .padding(.top, 6)

                    Spacer(minLength: 0)
                }
                .padding(.bottom, 200)

                TransactionDrawer(transactions: transactions)
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheetKind) { TransferSheet(kind: $0) }
        }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
