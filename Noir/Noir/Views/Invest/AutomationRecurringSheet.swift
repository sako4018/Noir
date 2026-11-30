import SwiftUI
import SwiftData

struct AutomationRecurringSheet: View {
    let symbol: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""
    @State private var frequency = "week"
    @State private var errorText: String?

    private var amount: Double { MoneyFormat.parse(amountText) ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(title: "Автоматична покупка", subtitle: symbol)
            AmountField(label: "Сума за всяка покупка", text: $amountText)
            HStack(spacing: 22) {
                UnderlineAction(title: "Всяка седмица", isSelected: frequency == "week") { frequency = "week" }
                UnderlineAction(title: "Всеки месец", isSelected: frequency == "month") { frequency = "month" }
            }
            Text("В симулатора седмица = 1 минута")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            if let errorText {
                Text(errorText)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.loss)
            }
            PrimaryButton(title: "Включи", isEnabled: amount > 0) { save() }
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
        .background(NoirSpotlight(.market))
        .onChange(of: amountText) { errorText = nil }
    }

    private func save() {
        guard amount > 0 else {
            errorText = "Въведи сума, по-голяма от нула."
            return
        }
        let next = Date.now.addingTimeInterval(AutomationProcessor.interval(forFrequency: frequency))
        context.insert(RecurringBuy(symbol: symbol, amountEUR: amount, frequencyRaw: frequency, nextDate: next))
        do {
            try context.save()
            dismiss()
        } catch {
            errorText = "Не успях да запазя. Опитай пак."
        }
    }
}
