import Foundation
import SwiftData

enum AssetKind: String, Codable {
    case stock
    case etf   // index fund, e.g. NASDAQ 100 or S&P 500

    var title: String { self == .stock ? "Акция" : "Индексен фонд (ETF)" }
}

/// A tradable asset. Not stored: the catalog lives in MarketSimulator. Prices are simulated, in EUR.
struct Asset: Identifiable, Hashable {
    let symbol: String
    let name: String
    let kind: AssetKind
    var price: Double
    var openPrice: Double          // price at the start of the day (saved between launches)
    var history: [Double]          // recent prices, oldest first, for charts

    var id: String { symbol }
    var change: Double { price - openPrice }
    var changePercent: Double { openPrice == 0 ? 0 : change / openPrice * 100 }
}

/// Shares the user owns.
@Model
final class Holding {
    var id: UUID
    var symbol: String
    var quantity: Double
    var averagePrice: Double   // EUR per share

    init(symbol: String, quantity: Double, averagePrice: Double) {
        self.id = UUID()
        self.symbol = symbol
        self.quantity = quantity
        self.averagePrice = averagePrice
    }
}

/// One buy or sell.
@Model
final class Trade {
    var id: UUID
    var symbol: String
    var isBuy: Bool
    var quantity: Double
    var price: Double
    var date: Date

    var total: Double { quantity * price }

    init(symbol: String, isBuy: Bool, quantity: Double, price: Double, date: Date = .now) {
        self.id = UUID()
        self.symbol = symbol
        self.isBuy = isBuy
        self.quantity = quantity
        self.price = price
        self.date = date
    }
}

/// Automatic purchase: buys for a fixed EUR amount every week or month (simulated time).
@Model
final class RecurringBuy {
    var id: UUID
    var symbol: String
    var amountEUR: Double
    var frequencyRaw: String   // "week" or "month"
    var nextDate: Date
    var isActive: Bool

    var isWeekly: Bool { frequencyRaw == "week" }

    init(symbol: String, amountEUR: Double, frequencyRaw: String, nextDate: Date, isActive: Bool = true) {
        self.id = UUID()
        self.symbol = symbol
        self.amountEUR = amountEUR
        self.frequencyRaw = frequencyRaw
        self.nextDate = nextDate
        self.isActive = isActive
    }
}

/// Buy when the price falls to the target, or sell when it rises to the target.
@Model
final class PriceOrder {
    var id: UUID
    var symbol: String
    var isBuy: Bool
    var targetPrice: Double
    var quantity: Double
    var createdAt: Date
    var isFilled: Bool
    var filledAt: Date?

    init(symbol: String, isBuy: Bool, targetPrice: Double, quantity: Double, createdAt: Date = .now) {
        self.id = UUID()
        self.symbol = symbol
        self.isBuy = isBuy
        self.targetPrice = targetPrice
        self.quantity = quantity
        self.createdAt = createdAt
        self.isFilled = false
        self.filledAt = nil
    }
}

/// All SwiftData model types, used to build the ModelContainer.
enum NoirSchema {
    static let models: [any PersistentModel.Type] = [
        Account.self, Transaction.self, Card.self, Budget.self, SavingsGoal.self,
        AppNotification.self, Holding.self, Trade.self, RecurringBuy.self, PriceOrder.self
    ]
}
