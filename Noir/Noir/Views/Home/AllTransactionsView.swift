import SwiftUI
import SwiftData

/// Full list of transactions with search.
struct AllTransactionsView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @State private var searchText = ""

    private var filtered: [Transaction] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        if query.isEmpty { return transactions }
        return transactions.filter {
            $0.title.localizedCaseInsensitiveContains(query)
            || $0.category.title.localizedCaseInsensitiveContains(query)
            || $0.note.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        ZStack {
            NoirColor.background.ignoresSafeArea()
            BackgroundLines().ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if filtered.isEmpty {
                        EmptyStateView(systemImage: "magnifyingglass", title: "Няма движения",
                                       message: searchText.isEmpty ? "Още няма движения." : "Нищо не съвпада с търсенето.")
                    } else {
                        ForEach(filtered) { transaction in
                            NavigationLink {
                                TransactionDetailView(transaction: transaction)
                            } label: {
                                TransactionRow(transaction: transaction)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.top, 12)
                .padding(.bottom, 110)
            }
        }
        .navigationTitle("Всички движения")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Търси движение")
    }
}
