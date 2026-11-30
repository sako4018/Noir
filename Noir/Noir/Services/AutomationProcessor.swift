import Foundation
import SwiftData

/// Runs recurring buys and price orders. Call `run(context:)` every few seconds.
enum AutomationProcessor {
    /// Simulator time compression: a "week" is 60 s and a "month" is 240 s of real time.
    static let weekSeconds: TimeInterval = 60
    static let monthSeconds: TimeInterval = 240

    static func interval(forFrequency raw: String) -> TimeInterval {
        raw == "week" ? weekSeconds : monthSeconds
    }

    @MainActor
    static func run(context: ModelContext) {
        let market = MarketSimulator.shared
        let accounts = (try? context.fetch(FetchDescriptor<Account>())) ?? []
        guard let cash = accounts.first(where: { $0.kind == .investing }) else { return }
        let now = Date.now

        let recurring = (try? context.fetch(FetchDescriptor<RecurringBuy>())) ?? []
        for item in recurring where item.isActive {
            var guardCount = 0
            while item.nextDate <= now && guardCount < 12 {   // after a long pause, catch up at most 12 rounds
                guardCount += 1
                guard let price = market.asset(item.symbol)?.price, price > 0 else { break }
                do {
                    try market.buy(item.symbol, quantity: item.amountEUR / price, cash: cash, context: context)
                    context.insert(AppNotification(
                        title: "Автоматична покупка",
                        message: "Купени \(item.symbol) за \(MoneyFormat.amount(item.amountEUR))."))
                } catch {
                    // Not enough cash: skip this round, keep the plan active.
                    context.insert(AppNotification(
                        title: "Пропусната покупка",
                        message: "Няма достатъчно пари за \(item.symbol) (\(MoneyFormat.amount(item.amountEUR)))."))
                }
                item.nextDate = item.nextDate.addingTimeInterval(interval(forFrequency: item.frequencyRaw))
            }
            if item.nextDate <= now {
                item.nextDate = now.addingTimeInterval(interval(forFrequency: item.frequencyRaw))
            }
        }

        let orders = (try? context.fetch(FetchDescriptor<PriceOrder>())) ?? []
        for order in orders where !order.isFilled {
            guard let price = market.asset(order.symbol)?.price else { continue }
            let reached = order.isBuy ? price <= order.targetPrice : price >= order.targetPrice
            guard reached else { continue }
            do {
                if order.isBuy {
                    try market.buy(order.symbol, quantity: order.quantity, cash: cash, context: context)
                } else {
                    try market.sell(order.symbol, quantity: order.quantity, cash: cash, context: context)
                }
                order.isFilled = true
                order.filledAt = now
                context.insert(AppNotification(
                    title: "Поръчката е изпълнена",
                    message: "\(order.isBuy ? "Купени" : "Продадени") \(order.quantity.formatted(.number.precision(.fractionLength(0...4)))) бр. \(order.symbol) по \(MoneyFormat.amount(price))."))
            } catch {
                // Not enough cash or shares yet: stay open and try again later.
            }
        }
        try? context.save()
    }
}
