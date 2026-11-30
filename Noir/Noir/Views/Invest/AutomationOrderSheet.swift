import SwiftUI
import SwiftData

struct AutomationOrderSheet: View {
    let symbol: String

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var holdings: [Holding]
    @State private var isBuy = true
    @State private var priceText = ""
    @State private var quantityText = ""
    @State private var errorText: String?

    private var asset: Asset? { MarketSimulator.shared.asset(symbol) }
    private var target: Double { MoneyFormat.parse(priceText) ?? 0 }
    private var quantity: Double { MoneyFormat.parse(quantityText) ?? 0 }
    private var owned: Double { holdings.first { $0.symbol == symbol }?.quantity ?? 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(title: "Поръчка при цена",
                        subtitle: asset.map { "\(symbol) · сега \(MoneyFormat.amount($0.price))" })
            HStack(spacing: 22) {
                UnderlineAction(title: "Купи", isSelected: isBuy) { isBuy = true }
                UnderlineAction(title: "Продай", isSelected: !isBuy) { isBuy = false }
            }
            Text(isBuy ? "Купи, когато цената падне до…" : "Продай, когато цената стигне…")
                .font(NoirFont.body)
                .foregroundStyle(NoirColor.textPrimary)
            AmountField(label: "Целева цена", text: $priceText)
            VStack(alignment: .leading, spacing: 6) {
                Text("Брой дялове")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                TextField("0", text: $quantityText)
                    .keyboardType(.decimalPad)
                    .font(NoirFont.section)
                    .foregroundStyle(NoirColor.textPrimary)
                    .padding(.horizontal, 16)
                    .frame(height: NoirLayout.buttonHeight)
                    .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                    .accessibilityLabel("Брой дялове")
            }
            if !isBuy {
                Text("Налични дялове: \(qty(owned))")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            if let errorText {
                Text(errorText)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.loss)
            }
            PrimaryButton(title: "Създай поръчка", isEnabled: target > 0 && quantity > 0) { save() }
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
        .background(NoirSpotlight(.market))
        .onChange(of: priceText) { errorText = nil }
        .onChange(of: quantityText) { errorText = nil }
        .onChange(of: isBuy) { errorText = nil }
    }

    private func save() {
        guard target > 0, quantity > 0 else {
            errorText = "Въведи цена и количество, по-големи от нула."
            return
        }
        if !isBuy && quantity > owned {
            errorText = "Нямаш толкова дялове за продажба."
            return
        }
        context.insert(PriceOrder(symbol: symbol, isBuy: isBuy, targetPrice: target, quantity: quantity))
        do {
            try context.save()
            dismiss()
        } catch {
            errorText = "Не успях да запазя. Опитай пак."
        }
    }
}
