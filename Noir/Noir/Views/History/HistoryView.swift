import SwiftUI
import SwiftData

/// "История" (approved 2026-11-30): replaces Анализ. Only the history of what happened —
/// payments, transfers and stock trades — newest first, grouped by day. No budgets or charts.
struct HistoryView: View {
    @Query(sort: \Transaction.date, order: .reverse) private var transactions: [Transaction]
    @Query(sort: \Trade.date, order: .reverse) private var trades: [Trade]
    @AppStorage("hideBalances") private var hideBalances = false

    @State private var filter: Filter = .all
    @State private var search = ""

    enum Filter: String, CaseIterable, Identifiable {
        case all = "Всички", money = "Пари", stocks = "Акции"
        var id: String { rawValue }
    }

    /// One line in the history, either a bank movement or a trade.
    private struct Entry: Identifiable {
        let id: UUID
        let date: Date
        let title: String
        let detail: String
        let amount: Double
        let letter: String
        let transaction: Transaction?
    }

    private var entries: [Entry] {
        var list: [Entry] = []
        if filter != .stocks {
            list += transactions.map {
                Entry(id: $0.id, date: $0.date, title: $0.title, detail: $0.category.title,
                      amount: $0.amount, letter: $0.title, transaction: $0)
            }
        }
        if filter != .money {
            list += trades.map {
                Entry(id: $0.id, date: $0.date,
                      title: "\($0.isBuy ? "Покупка" : "Продажба") · \($0.symbol)",
                      detail: "\($0.quantity.formatted(.number.precision(.fractionLength(0...4)))) бр. по \(MoneyFormat.amount($0.price))",
                      amount: $0.isBuy ? -$0.total : $0.total, letter: $0.symbol, transaction: nil)
            }
        }
        let query = search.trimmingCharacters(in: .whitespaces)
        if !query.isEmpty {
            list = list.filter { $0.title.localizedCaseInsensitiveContains(query)
                || $0.detail.localizedCaseInsensitiveContains(query) }
        }
        return list.sorted { $0.date > $1.date }
    }

    private var days: [(day: Date, items: [Entry])] {
        let calendar = Calendar.current
        let groups = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
        return groups.keys.sorted(by: >).map { ($0, groups[$0]!.sorted { $0.date > $1.date }) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirSpotlight(.quiet)
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        HStack(spacing: 24) {
                            ForEach(Filter.allCases) { item in
                                UnderlineAction(title: item.rawValue, isSelected: filter == item) {
                                    filter = item
                                }
                            }
                            Spacer()
                        }

                        if days.isEmpty {
                            Text(search.isEmpty ? "Още няма история." : "Нищо не е намерено.")
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textSecondary)
                                .padding(.top, 40)
                        }

                        ForEach(days, id: \.day) { group in
                            HStack {
                                CapsCaption(text: dayTitle(group.day))
                                Spacer()
                                Text(MoneyFormat.privacy(MoneyFormat.signed(group.items.reduce(0) { $0 + $1.amount }),
                                                         hidden: hideBalances))
                                    .font(NoirFont.label)
                                    .monospacedDigit()
                                    .foregroundStyle(NoirColor.textSecondary)
                            }
                            .padding(.top, 22)
                            .padding(.bottom, 4)
                            .accessibilityElement(children: .combine)

                            ForEach(group.items) { entry in
                                if let transaction = entry.transaction {
                                    NavigationLink {
                                        TransactionDetailView(transaction: transaction)
                                    } label: { row(entry) }
                                    .buttonStyle(.plain)
                                } else {
                                    row(entry)
                                }
                                Divider().overlay(NoirColor.divider)
                            }
                        }
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.bottom, 110)   // floating tab bar
                }
            }
            .navigationTitle("История")
            .searchable(text: $search, prompt: "Търси")
        }
    }

    private func row(_ entry: Entry) -> some View {
        HStack(spacing: 12) {
            MetalMonogram(letter: entry.letter, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .lineLimit(1)
                Text("\(entry.date.formatted(.dateTime.hour().minute())) · \(entry.detail)")
                    .font(NoirFont.label)
                    .monospacedDigit()
                    .foregroundStyle(NoirColor.textSecondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(MoneyFormat.privacy(entry.amount > 0 ? MoneyFormat.signed(entry.amount)
                                                      : MoneyFormat.amount(entry.amount),
                                     hidden: hideBalances))
                .font(NoirFont.body)
                .monospacedDigit()
                .foregroundStyle(entry.amount > 0 && !hideBalances ? NoirColor.income : NoirColor.textPrimary)
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }

    private func dayTitle(_ day: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(day) { return "Днес" }
        if calendar.isDateInYesterday(day) { return "Вчера" }
        return day.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "bg_BG")))
    }
}

#Preview {
    HistoryView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
