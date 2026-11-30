import SwiftUI
import SwiftData

struct AutomationListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \RecurringBuy.nextDate) private var recurring: [RecurringBuy]
    @Query(sort: \PriceOrder.createdAt, order: .reverse) private var orders: [PriceOrder]

    private var activeRecurring: [RecurringBuy] { recurring.filter { $0.isActive } }

    var body: some View {
        ZStack {
            NoirColor.background.ignoresSafeArea()
            List {
                Section {
                    if activeRecurring.isEmpty {
                        emptyText("Няма автоматични покупки.")
                    }
                    ForEach(activeRecurring) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(item.symbol) · \(MoneyFormat.amount(item.amountEUR))")
                                .font(NoirFont.body)
                                .foregroundStyle(NoirColor.textPrimary)
                            Text("\(item.isWeekly ? "Всяка седмица" : "Всеки месец") · следваща: \(item.nextDate.formatted(date: .omitted, time: .standard))")
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                        .listRowBackground(NoirColor.surface)
                    }
                    .onDelete { offsets in
                        for index in offsets { context.delete(activeRecurring[index]) }
                        try? context.save()
                    }
                } header: {
                    header("Автоматични покупки")
                }
                Section {
                    if orders.isEmpty {
                        emptyText("Няма поръчки при цена.")
                    }
                    ForEach(orders) { order in
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(order.isBuy ? "Купи" : "Продай") \(qty(order.quantity)) бр. \(order.symbol)")
                                .font(NoirFont.body)
                                .foregroundStyle(NoirColor.textPrimary)
                            Text(order.isFilled
                                 ? "Изпълнена по \(MoneyFormat.amount(order.targetPrice)) (цел)"
                                 : "\(order.isBuy ? "Когато цената падне до" : "Когато цената стигне") \(MoneyFormat.amount(order.targetPrice))")
                                .font(NoirFont.secondary)
                                .foregroundStyle(order.isFilled ? NoirColor.income : NoirColor.textSecondary)
                        }
                        .listRowBackground(NoirColor.surface)
                    }
                    .onDelete { offsets in
                        for index in offsets { context.delete(orders[index]) }
                        try? context.save()
                    }
                } header: {
                    header("Поръчки при цена")
                }
            }
            .scrollContentBackground(.hidden)
        }
        .navigationTitle("Автоматизации")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func header(_ text: String) -> some View {
        Text(text)
            .font(NoirFont.section)
            .foregroundStyle(NoirColor.textPrimary)
            .textCase(nil)
    }

    private func emptyText(_ text: String) -> some View {
        Text(text)
            .font(NoirFont.secondary)
            .foregroundStyle(NoirColor.textSecondary)
            .listRowBackground(NoirColor.surface)
    }
}
