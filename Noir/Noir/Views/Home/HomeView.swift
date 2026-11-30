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

                PortfolioDrawer(onOpenInvest: { selectedTab = 2 })
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheetKind) { TransferSheet(kind: $0) }
        }
    }
}

#Preview {
    HomeView(selectedTab: .constant(0))
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
