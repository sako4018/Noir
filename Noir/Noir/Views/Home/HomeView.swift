import SwiftUI
import SwiftData

/// Home, direction C "Предмет" (approved 2026-11-30): a pile of real-looking cards that move
/// with the phone, the total balance, text actions, and movements in a pull-up drawer.
struct HomeView: View {
    @Binding var selectedTab: Int
    @Query private var accounts: [Account]
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query private var cards: [Card]
    @AppStorage("userName") private var userName = "Потребител"
    @AppStorage("hideBalances") private var hideBalances = false

    @State private var sheetKind: TransferKind?
    /// Lower part: portfolio or movements (switcher variant C, 2026-11-30).
    @State private var lower: Lower = .portfolio
    enum Lower: Hashable { case portfolio, movements }
    /// Coming back from Cards the cards start upright and lie down again (2026-11-30).
    @State private var upright = false

    /// Sum of all accounts, converted to EUR.
    private var totalEUR: Double {
        accounts.reduce(0) { $0 + $1.balance * BankService.rate(from: $1.currency, to: "EUR") }
    }

    /// Metal card first, then the rest.
    private var orderedCards: [Card] {
        cards.sorted { !$0.isVirtual && $1.isVirtual }
    }

    /// Hiding is instant; showing again needs Face ID.
    private func toggleHidden() {
        if !hideBalances {
            withAnimation(.snappy) { hideBalances = true }
            return
        }
        Task {
            if await PrivacyLock.authenticate() {
                withAnimation(.snappy) { hideBalances = false }
            }
        }
    }

    private var movements: some View {
        VStack(spacing: 0) {
            if transactions.isEmpty {
                Text("Още няма движения")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                    .padding(.top, 8)
            }
            ForEach(transactions.prefix(8)) { transaction in
                NavigationLink {
                    TransactionDetailView(transaction: transaction)
                } label: {
                    MonogramRow(transaction: transaction)
                }
                .buttonStyle(.plain)
                Divider().overlay(NoirColor.divider)
            }
            if transactions.count > 8 {
                NavigationLink {
                    AllTransactionsView()
                } label: {
                    Text("Виж всички →")
                        .font(NoirFont.secondary.weight(.semibold))
                        .foregroundStyle(NoirColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirSpotlight()

                ScrollView {
                VStack(spacing: 0) {
                    if !orderedCards.isEmpty {
                        CardStack(cards: orderedCards, holder: CardNumber.holderName(userName), upright: upright,
                                  onTap: { selectedTab = 1 })
                    }

                    VStack(spacing: 2) {
                        HStack(spacing: 6) {
                            Text("ОБЩО САЛДО")
                                .tracking(2.4)
                            Image(systemName: hideBalances ? "eye.slash" : "eye")
                        }
                        .font(NoirFont.label)
                        .foregroundStyle(NoirColor.textSecondary)
                        Text(MoneyFormat.privacy(MoneyFormat.amount(totalEUR), hidden: hideBalances))
                            .font(.custom(NoirFont.family, size: 44, relativeTo: .largeTitle).weight(.light))
                            .monospacedDigit()
                            .foregroundStyle(NoirColor.textPrimary)
                            .contentTransition(.numericText())
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .padding(.top, 18)
                    .contentShape(Rectangle())
                    .onTapGesture { toggleHidden() }
                    .sensoryFeedback(.selection, trigger: hideBalances)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint(hideBalances ? "Докосни, за да покажеш сумите" : "Докосни, за да скриеш сумите")

                    MoneyActions { sheetKind = $0 }
                    .padding(.top, 6)

                    NoirSegment(options: [(Lower.portfolio, "Портфейл"), (.movements, "Движения")],
                                selection: $lower)
                        .padding(.horizontal, NoirLayout.screenMargin)
                        .padding(.top, 26)

                    Group {
                        switch lower {
                        case .portfolio:
                            PortfolioSection(onOpenInvest: { selectedTab = 2 })
                        case .movements:
                            movements
                        }
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.top, 16)
                }
                .padding(.bottom, 110)   // floating tab bar
                }
                .scrollIndicators(.hidden)
            }
            .toolbar(.hidden, for: .navigationBar)
            .onChange(of: selectedTab) { old, new in
                guard old == 1, new == 0 else { return }
                upright = true
                withAnimation(.spring(response: 0.7, dampingFraction: 0.72).delay(0.05)) { upright = false }
            }
            .sheet(item: $sheetKind) { TransferSheet(kind: $0) }
        }
    }
}

#Preview {
    HomeView(selectedTab: .constant(0))
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
