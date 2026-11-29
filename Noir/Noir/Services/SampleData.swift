import Foundation
import SwiftData

/// Creates the user's accounts on first launch, using the amounts they typed in onboarding,
/// plus realistic sample history so the app does not look empty.
enum SampleData {
    static func setUp(mainBalance: Double, investingCash: Double,
                      includeSampleHistory: Bool, context: ModelContext) {
        let main = Account(name: "Основна сметка", kind: .main, balance: mainBalance)
        let savings = Account(name: "Спестовна сметка", kind: .savings, balance: 0)
        let investing = Account(name: "Сметка за акции", kind: .investing, balance: investingCash)
        let usd = Account(name: "Доларова сметка", kind: .currency, currency: "USD", balance: 0)
        [main, savings, investing, usd].forEach { context.insert($0) }

        context.insert(Card(name: "Noir Виртуална", last4: "4821", expiry: "12/29", isVirtual: true,
                            monthlyLimit: 2000, spentThisMonth: 0))
        context.insert(Card(name: "Noir Метална", last4: "7310", expiry: "08/30", isVirtual: false,
                            monthlyLimit: 5000, spentThisMonth: 0))

        if includeSampleHistory {
            let day: TimeInterval = 86_400
            let items: [(String, TransactionCategory, Double, Double)] = [
                ("Apple Store", .shopping, -129.00, 0),
                ("Заплата", .income, 3450.00, 1),
                ("Uber", .transport, -18.40, 2),
                ("Lidl", .food, -64.35, 2),
                ("Netflix", .entertainment, -15.99, 4),
                ("Електричество", .bills, -82.10, 6),
                ("Аптека", .health, -23.80, 7),
                ("Кафе", .food, -4.60, 8),
                ("Кино", .entertainment, -22.00, 10),
                ("Наем", .bills, -650.00, 12),
                ("Zara", .shopping, -89.90, 14),
                ("Метро карта", .transport, -25.00, 18)
            ]
            for (title, category, amount, daysAgo) in items {
                context.insert(Transaction(title: title, category: category, amount: amount,
                                           date: .now.addingTimeInterval(-daysAgo * day),
                                           accountID: main.id))
            }
            context.insert(Budget(category: .food, monthlyLimit: 400))
            context.insert(Budget(category: .shopping, monthlyLimit: 300))
            context.insert(Budget(category: .transport, monthlyLimit: 120))
            context.insert(Budget(category: .entertainment, monthlyLimit: 100))
            context.insert(SavingsGoal(title: "Пътуване до Япония", symbol: "airplane", target: 3000, saved: 850))
            context.insert(SavingsGoal(title: "Нов лаптоп", symbol: "laptopcomputer", target: 1800, saved: 1200))
            context.insert(AppNotification(title: "Добре дошъл в Noir", message: "Всичко тук е симулирано — експериментирай спокойно."))
        }
        try? context.save()
    }

    /// Deletes everything (Profile → "Започни отначало").
    static func reset(context: ModelContext) {
        for model in NoirSchema.models {
            try? context.delete(model: model)
        }
        try? context.save()
    }
}
