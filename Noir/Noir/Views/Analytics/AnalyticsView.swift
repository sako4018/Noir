import SwiftUI
import SwiftData
import Charts

struct CategorySpend: Identifiable {
    let category: TransactionCategory
    let amount: Double
    var id: String { category.rawValue }
}

enum AnalyticsPalette {
    static let shades: [Color] = [
        Color(red: 0.18, green: 0.42, blue: 1.0),
        Color(red: 0.36, green: 0.55, blue: 1.0),
        Color(red: 0.08, green: 0.19, blue: 0.43),
        Color(red: 0.56, green: 0.69, blue: 1.0),
        Color(red: 0.79, green: 0.84, blue: 0.94),
        Color(red: 0.45, green: 0.48, blue: 0.55),
        Color(red: 0.25, green: 0.28, blue: 0.35)
    ]
    static func color(_ index: Int) -> Color { shades[index % shades.count] }
}

struct AnalyticsView: View {
    @Query private var transactions: [Transaction]
    @Query private var budgets: [Budget]
    @Query private var goals: [SavingsGoal]

    @State private var budgetSheet: BudgetSheetTarget?
    @State private var addMoneyGoal: SavingsGoal?
    @State private var showNewGoal = false

    /// Spending (EUR, money out, no transfers/investing) in the current month.
    private var monthSpending: [Transaction] {
        let calendar = Calendar.current
        return transactions.filter {
            $0.amount < 0 && $0.currency == "EUR"
                && $0.category != .transfer && $0.category != .investing && $0.category != .income
                && calendar.isDate($0.date, equalTo: .now, toGranularity: .month)
        }
    }

    private var categorySpends: [CategorySpend] {
        var totals: [TransactionCategory: Double] = [:]
        for t in monthSpending {
            totals[t.category, default: 0] += abs(t.amount)
        }
        return totals.map { CategorySpend(category: $0.key, amount: $0.value) }
            .sorted { $0.amount > $1.amount }
    }

    private var total: Double { categorySpends.reduce(0) { $0 + $1.amount } }

    private func spent(in category: TransactionCategory) -> Double {
        categorySpends.first { $0.category == category }?.amount ?? 0
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirColor.background.ignoresSafeArea()
                BackgroundLines().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        spendingSection
                        budgetsSection
                        goalsSection
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle("Анализ")
            .sheet(item: $budgetSheet) { target in
                BudgetEditSheet(budget: target.budget)
            }
            .sheet(item: $addMoneyGoal) { goal in
                AddToGoalSheet(goal: goal)
            }
            .sheet(isPresented: $showNewGoal) {
                NewGoalSheet()
            }
        }
    }

    // MARK: Spending

    private var spendingSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Разходи този месец")
            SurfaceCard {
                if categorySpends.isEmpty {
                    EmptyStateView(systemImage: "chart.pie",
                                   title: "Няма разходи",
                                   message: "Когато похарчиш нещо този месец, ще го видиш тук.")
                } else {
                    Text(MoneyFormat.amount(total))
                        .font(NoirFont.amount)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textPrimary)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Chart(Array(categorySpends.enumerated()), id: \.element.id) { index, item in
                        SectorMark(angle: .value("Сума", item.amount),
                                   innerRadius: .ratio(0.62),
                                   angularInset: 2)
                            .cornerRadius(4)
                            .foregroundStyle(AnalyticsPalette.color(index))
                    }
                    .frame(height: 220)
                    .accessibilityLabel("Диаграма на разходите по категории")
                    VStack(spacing: 12) {
                        ForEach(Array(categorySpends.enumerated()), id: \.element.id) { index, item in
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(AnalyticsPalette.color(index))
                                    .frame(width: 12, height: 12)
                                Image(systemName: item.category.symbol)
                                    .foregroundStyle(NoirColor.textSecondary)
                                    .frame(width: 22)
                                Text(item.category.title)
                                    .font(NoirFont.body)
                                    .foregroundStyle(NoirColor.textPrimary)
                                Spacer()
                                Text(MoneyFormat.amount(item.amount))
                                    .font(NoirFont.body)
                                    .monospacedDigit()
                                    .foregroundStyle(NoirColor.textPrimary)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
            }
        }
    }

    // MARK: Budgets

    private var budgetsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Бюджети", actionTitle: "Добави") {
                budgetSheet = BudgetSheetTarget(budget: nil)
            }
            if budgets.isEmpty {
                SurfaceCard {
                    EmptyStateView(systemImage: "gauge.with.dots.needle.33percent",
                                   title: "Няма бюджети",
                                   message: "Задай месечен лимит за категория, за да следиш разходите си.")
                }
            } else {
                ForEach(budgets) { budget in
                    Button {
                        budgetSheet = BudgetSheetTarget(budget: budget)
                    } label: {
                        BudgetCard(budget: budget, spent: spent(in: budget.category))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Goals

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Спестовни цели", actionTitle: "Нова цел") {
                showNewGoal = true
            }
            if goals.isEmpty {
                SurfaceCard {
                    EmptyStateView(systemImage: "target",
                                   title: "Няма цели",
                                   message: "Създай цел и добавяй пари към нея.")
                }
            } else {
                ForEach(goals) { goal in
                    GoalCard(goal: goal) { addMoneyGoal = goal }
                }
            }
        }
    }
}

struct BudgetSheetTarget: Identifiable {
    let id = UUID()
    let budget: Budget?
}

struct ProgressBar: View {
    let fraction: Double
    let color: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(NoirColor.divider)
                Capsule().fill(color)
                    .frame(width: proxy.size.width * min(max(fraction, 0), 1))
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

struct BudgetCard: View {
    let budget: Budget
    let spent: Double

    private var isOver: Bool { spent > budget.monthlyLimit }
    private var fraction: Double { budget.monthlyLimit > 0 ? spent / budget.monthlyLimit : 0 }

    var body: some View {
        SurfaceCard {
            HStack(spacing: 12) {
                Image(systemName: budget.category.symbol)
                    .foregroundStyle(NoirColor.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                Text(budget.category.title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                Spacer()
                Text("\(MoneyFormat.amount(spent)) от \(MoneyFormat.amount(budget.monthlyLimit))")
                    .font(NoirFont.secondary)
                    .monospacedDigit()
                    .foregroundStyle(isOver ? NoirColor.loss : NoirColor.textSecondary)
            }
            ProgressBar(fraction: fraction, color: isOver ? NoirColor.loss : NoirColor.accent)
            if isOver {
                Text("Превишен с \(MoneyFormat.amount(spent - budget.monthlyLimit))")
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.loss)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct GoalCard: View {
    let goal: SavingsGoal
    let onAdd: () -> Void

    private var fraction: Double { goal.target > 0 ? goal.saved / goal.target : 0 }

    var body: some View {
        SurfaceCard {
            HStack(spacing: 12) {
                Image(systemName: goal.symbol)
                    .foregroundStyle(NoirColor.textPrimary)
                    .frame(width: 40, height: 40)
                    .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                VStack(alignment: .leading, spacing: 2) {
                    Text(goal.title)
                        .font(NoirFont.body)
                        .foregroundStyle(NoirColor.textPrimary)
                    Text("\(MoneyFormat.amount(goal.saved)) от \(MoneyFormat.amount(goal.target))")
                        .font(NoirFont.secondary)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textSecondary)
                }
                Spacer()
                Text("\(Int((min(fraction, 1) * 100).rounded())) %")
                    .font(NoirFont.body)
                    .monospacedDigit()
                    .foregroundStyle(NoirColor.textPrimary)
            }
            ProgressBar(fraction: fraction, color: fraction >= 1 ? NoirColor.income : NoirColor.accent)
            Button(action: onAdd) {
                Text("Добави пари към целта")
                    .font(NoirFont.secondary.weight(.semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 44)
                    .background(NoirColor.tile, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    AnalyticsView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
