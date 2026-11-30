import SwiftUI
import SwiftData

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

    var body: some View {
        NavigationStack {
            ZStack {
                NoirColor.background.ignoresSafeArea()
                BackgroundLines().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        Text("Здравей")
                            .font(NoirFont.screenTitle)
                            .foregroundStyle(NoirColor.textPrimary)

                        VStack(alignment: .leading, spacing: 4) {
                            Text("Общо салдо · \(accounts.count) сметки")
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textSecondary)
                            Text(MoneyFormat.amount(totalEUR))
                                .font(NoirFont.amount)
                                .monospacedDigit()
                                .foregroundStyle(NoirColor.textPrimary)
                                .contentTransition(.numericText())
                        }

                        if let card = cards.first(where: { !$0.isVirtual }) ?? cards.first {
                            PlatinumCard(number: CardNumber.full(for: card),
                                         holder: CardNumber.holderName(userName),
                                         expiry: card.expiry,
                                         tier: card.isVirtual ? "VIRTUAL" : "PLATINUM",
                                         isFrozen: card.isFrozen)
                        }

                        HStack(spacing: 8) {
                            ForEach(TransferKind.allCases) { kind in
                                QuickActionButton(title: kind.title, systemImage: kind.symbol,
                                                  isPrimary: kind == .send) {
                                    sheetKind = kind
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            SectionHeader(title: "Последни движения") // link added below
                                .overlay(alignment: .trailing) {
                                    NavigationLink("Виж всички") { AllTransactionsView() }
                                        .font(NoirFont.secondary)
                                        .foregroundStyle(NoirColor.textSecondary)
                                }
                            if transactions.isEmpty {
                                EmptyStateView(systemImage: "tray", title: "Още няма движения",
                                               message: "Тук ще се появят плащанията и преводите ти.")
                            } else {
                                ForEach(transactions.prefix(5)) { transaction in
                                    NavigationLink {
                                        TransactionDetailView(transaction: transaction)
                                    } label: {
                                        TransactionRow(transaction: transaction)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.top, 12)
                    .padding(.bottom, 110) // room for the floating tab bar
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(item: $sheetKind) { TransferSheet(kind: $0) }
        }
    }
}

#Preview {
    HomeView()
        .modelContainer(for: [Account.self, Transaction.self], inMemory: true)
}
