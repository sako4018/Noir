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

/// All SwiftData model types, used to build the ModelContainer.
enum NoirSchema {
    static let models: [any PersistentModel.Type] = [
        Account.self, Transaction.self, Card.self, Budget.self, SavingsGoal.self,
        AppNotification.self, Holding.self, Trade.self
    ]
}
