import SwiftUI
import SwiftData

/// Full list of transactions with search.
struct AllTransactionsView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @AppStorage("hideBalances") private var hideBalances = false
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
            NoirSpotlight(.quiet)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if filtered.isEmpty {
                        EmptyStateView(systemImage: "magnifyingglass", title: "Няма движения",
                                       message: searchText.isEmpty ? "Още няма движения." : "Нищо не съвпада с търсенето.")
                    } else {
                        ForEach(filtered) { transaction in
                            NavigationLink {
                                TransactionDetailView(transaction: transaction)
                            } label: {
                                row(transaction)
                            }
                            .buttonStyle(.plain)
                            Divider().overlay(NoirColor.divider)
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

    private func row(_ t: Transaction) -> some View {
        HStack(spacing: 12) {
            MetalMonogram(letter: t.title, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(t.title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .lineLimit(1)
                Text("\(t.date.formatted(.dateTime.day().month(.abbreviated).hour().minute())) · \(t.category.title)")
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(MoneyFormat.privacy(t.amount > 0 ? MoneyFormat.signed(t.amount, currency: t.currency)
                                                  : MoneyFormat.amount(t.amount, currency: t.currency),
                                     hidden: hideBalances))
                .font(NoirFont.body)
                .monospacedDigit()
                .foregroundStyle(t.amount > 0 && !hideBalances ? NoirColor.income : NoirColor.textPrimary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
