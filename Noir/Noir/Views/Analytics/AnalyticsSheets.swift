import SwiftUI
import SwiftData

struct BudgetEditSheet: View {
    let budget: Budget?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var category: TransactionCategory = .food
    @State private var limitText = ""

    private let categories: [TransactionCategory] =
        TransactionCategory.allCases.filter { $0 != .income && $0 != .transfer && $0 != .investing }

    private var limit: Double? {
        if let value = MoneyFormat.parse(limitText), value > 0 { return value }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SheetHeader(title: budget == nil ? "Нов бюджет" : "Промяна на бюджет",
                        subtitle: "Месечен лимит за категория")
            VStack(alignment: .leading, spacing: 6) {
                Text("Категория")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                Picker("Категория", selection: $category) {
                    ForEach(categories, id: \.self) { item in
                        Text(item.title).tag(item)
                    }
                }
                .pickerStyle(.menu)
                .tint(NoirColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .frame(height: NoirLayout.buttonHeight)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            }
            AmountField(label: "Месечен лимит", text: $limitText)
            Spacer()
            PrimaryButton(title: "Запази", isEnabled: limit != nil) { save() }
            if let budget {
                Button("Изтрий бюджета") {
                    context.delete(budget)
                    dismiss()
                }
                .font(NoirFont.body)
                .foregroundStyle(NoirColor.loss)
                .frame(maxWidth: .infinity)
            }
        }
        .padding(NoirLayout.screenMargin)
        .padding(.top, 8)
        .presentationDetents([.medium])
        .presentationBackground(NoirColor.sheet)
        .presentationCornerRadius(NoirLayout.sheetRadius)
        .onAppear {
            if let budget {
                category = budget.category
                limitText = String(format: "%.2f", budget.monthlyLimit).replacingOccurrences(of: ".", with: ",")
            }
        }
    }

    private func save() {
        guard let limit else { return }
        if let budget {
            budget.category = category
            budget.monthlyLimit = limit
        } else {
            context.insert(Budget(category: category, monthlyLimit: limit))
        }
        dismiss()
    }
}

struct AddToGoalSheet: View {
    let goal: SavingsGoal

    @Environment(\.dismiss) private var dismiss
    @State private var amountText = ""

    private var amount: Double? {
        if let value = MoneyFormat.parse(amountText), value > 0 { return value }
        return nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SheetHeader(title: "Добави пари към целта", subtitle: goal.title)
            AmountField(label: "Сума", text: $amountText)
            Spacer()
            PrimaryButton(title: "Добави", isEnabled: amount != nil) {
                if let amount { goal.saved += amount }
                dismiss()
            }
        }
        .padding(NoirLayout.screenMargin)
        .padding(.top, 8)
        .presentationDetents([.medium])
        .presentationBackground(NoirColor.sheet)
        .presentationCornerRadius(NoirLayout.sheetRadius)
    }
}

struct NewGoalSheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var targetText = ""
    @State private var symbol = "star"

    private let symbols = ["star", "airplane", "house", "car", "laptopcomputer", "gift", "graduationcap", "heart"]

    private var target: Double? {
        if let value = MoneyFormat.parse(targetText), value > 0 { return value }
        return nil
    }
    private var isValid: Bool { target != nil && !title.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            SheetHeader(title: "Нова цел")
            VStack(alignment: .leading, spacing: 6) {
                Text("Име")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                TextField("Например: Почивка", text: $title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .padding(.horizontal, 16)
                    .frame(height: NoirLayout.buttonHeight)
                    .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            }
            AmountField(label: "Желана сума", text: $targetText)
            HStack {
                ForEach(symbols, id: \.self) { item in
                    Button { symbol = item } label: {
                        Image(systemName: item)
                            .foregroundStyle(symbol == item ? Color.white : NoirColor.textPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(symbol == item ? NoirColor.accent : NoirColor.tile,
                                        in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(item)
                }
            }
            Spacer()
            PrimaryButton(title: "Създай", isEnabled: isValid) {
                if let target {
                    context.insert(SavingsGoal(title: title.trimmingCharacters(in: .whitespaces),
                                               symbol: symbol, target: target, saved: 0))
                }
                dismiss()
            }
        }
        .padding(NoirLayout.screenMargin)
        .padding(.top, 8)
        .presentationDetents([.large])
        .presentationBackground(NoirColor.sheet)
        .presentationCornerRadius(NoirLayout.sheetRadius)
    }
}
