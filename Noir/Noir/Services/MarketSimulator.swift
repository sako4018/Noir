import Foundation
import Observation
import SwiftData

enum TradeError: LocalizedError {
    case invalidQuantity
    case notEnoughCash
    case notEnoughShares
    case unknownAsset

    var errorDescription: String? {
        switch self {
        case .invalidQuantity: return "Въведи количество, по-голямо от нула."
        case .notEnoughCash: return "Нямаш достатъчно пари в сметката за акции."
        case .notEnoughShares: return "Нямаш толкова дялове за продажба."
        case .unknownAsset: return "Непознат актив."
        }
    }
}

/// Simulated stock market. Prices move randomly every few seconds. NOT real market data.
@Observable
final class MarketSimulator {
    static let shared = MarketSimulator()

    private(set) var assets: [Asset]
    private var timer: Timer?

    private init() {
        let catalog: [(String, String, AssetKind, Double)] = [
            ("NDX100", "NASDAQ 100 (симулиран ETF)", .etf, 452.30),
            ("SPX500", "S&P 500 (симулиран ETF)", .etf, 528.10),
            ("WORLD", "Световен индекс (симулиран ETF)", .etf, 98.40),
            ("NOVA", "Nova Tech", .stock, 182.50),
            ("ORBIT", "Orbit Space", .stock, 64.20),
            ("GREEN", "Green Energy", .stock, 23.75),
            ("MEDI", "MediCare Labs", .stock, 141.10),
            ("BYTE", "Byte Systems", .stock, 312.80),
            ("FOOD", "Fresh Foods", .stock, 47.60),
            ("AUTO", "Volt Motors", .stock, 205.30),
            ("BANKX", "Balkan Bank", .stock, 12.90),
            ("PLAY", "PlayWorld Games", .stock, 88.05)
        ]
        let saved = MarketSimulator.loadSaved()
        assets = catalog.map { symbol, name, kind, price in
            if let state = saved?.assets[symbol], let last = state.history.last {
                return Asset(symbol: symbol, name: name, kind: kind, price: last,
                             openPrice: state.openPrice, history: state.history)
            }
            return Asset(symbol: symbol, name: name, kind: kind, price: price, openPrice: price,
                         history: MarketSimulator.makeHistory(endingAt: price, kind: kind))
        }
        if let saved {
            catchUp(since: saved.savedAt)
        }
        save()
    }

    func asset(_ symbol: String) -> Asset? {
        assets.first { $0.symbol == symbol }
    }

    /// Starts moving prices. Safe to call more than once.
    func start() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
    }

    private func tick() {
        step(scale: 1)
        save()
    }

    /// One random price move for every asset. `scale` > 1 makes a bigger move (used to
    /// cover a long time in fewer steps).
    private func step(scale: Double) {
        for index in assets.indices {
            // ETFs move less than single stocks.
            let volatility = (assets[index].kind == .etf ? 0.0015 : 0.004) * scale
            let move = Double.random(in: -volatility...volatility) + 0.0001 * scale * scale
            let newPrice = max(1, assets[index].price * (1 + move))
            assets[index].price = (newPrice * 100).rounded() / 100
            assets[index].history.append(assets[index].price)
            if assets[index].history.count > 120 {
                assets[index].history.removeFirst()
            }
        }
    }

    // MARK: - Saving prices between launches

    private struct SavedAsset: Codable {
        var openPrice: Double
        var history: [Double]
    }

    private struct SavedMarket: Codable {
        var savedAt: Date
        var assets: [String: SavedAsset]
    }

    private static let storageKey = "market.state.v1"

    private static func loadSaved() -> SavedMarket? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(SavedMarket.self, from: data)
    }

    private func save() {
        var state = SavedMarket(savedAt: .now, assets: [:])
        for asset in assets {
            state.assets[asset.symbol] = SavedAsset(openPrice: asset.openPrice, history: asset.history)
        }
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }

    /// Moves prices as if the market kept running while the app was closed.
    /// Long gaps are covered in at most 120 bigger steps.
    private func catchUp(since savedAt: Date) {
        let missedTicks = Date.now.timeIntervalSince(savedAt) / 2.0
        guard missedTicks >= 1 else { return }
        let steps = Int(min(missedTicks, 120))
        // Random moves add up like sqrt(time), so each bigger step uses sqrt(ticks per step).
        // Capped so a very long gap does not make prices jump wildly.
        let scale = min(sqrt(missedTicks / Double(steps)), 6)
        // A new day starts a new "today" change.
        let newDay = !Calendar.current.isDateInToday(savedAt)
        if newDay {
            for index in assets.indices { assets[index].openPrice = assets[index].price }
        }
        for _ in 0..<steps { step(scale: scale) }
    }

    private static func makeHistory(endingAt price: Double, kind: AssetKind) -> [Double] {
        // Same step size as live ticks, so the made-up past and live prices look alike.
        let volatility = kind == .etf ? 0.0015 : 0.004
        var values = [price]
        for _ in 0..<119 {
            let previous = values[0] / (1 + Double.random(in: -volatility...volatility) + 0.0001)
            values.insert((previous * 100).rounded() / 100, at: 0)
        }
        return values
    }

    // MARK: - Trading

    func buy(_ symbol: String, quantity: Double, cash: Account, context: ModelContext) throws {
        guard quantity > 0 else { throw TradeError.invalidQuantity }
        guard let asset = asset(symbol) else { throw TradeError.unknownAsset }
        let cost = quantity * asset.price
        guard cash.balance >= cost else { throw TradeError.notEnoughCash }

        cash.balance -= cost
        let holdings = (try? context.fetch(FetchDescriptor<Holding>())) ?? []
        if let holding = holdings.first(where: { $0.symbol == symbol }) {
            let totalCost = holding.averagePrice * holding.quantity + cost
            holding.quantity += quantity
            holding.averagePrice = totalCost / holding.quantity
        } else {
            context.insert(Holding(symbol: symbol, quantity: quantity, averagePrice: asset.price))
        }
        context.insert(Trade(symbol: symbol, isBuy: true, quantity: quantity, price: asset.price))
        try context.save()
    }

    func sell(_ symbol: String, quantity: Double, cash: Account, context: ModelContext) throws {
        guard quantity > 0 else { throw TradeError.invalidQuantity }
        guard let asset = asset(symbol) else { throw TradeError.unknownAsset }
        let holdings = (try? context.fetch(FetchDescriptor<Holding>())) ?? []
        guard let holding = holdings.first(where: { $0.symbol == symbol }),
              holding.quantity >= quantity else { throw TradeError.notEnoughShares }

        cash.balance += quantity * asset.price
        holding.quantity -= quantity
        if holding.quantity < 0.0001 {
            context.delete(holding)
        }
        context.insert(Trade(symbol: symbol, isBuy: false, quantity: quantity, price: asset.price))
        try context.save()
    }

    /// Current value of all holdings in EUR.
    func portfolioValue(_ holdings: [Holding]) -> Double {
        holdings.reduce(0) { sum, holding in
            sum + holding.quantity * (asset(holding.symbol)?.price ?? holding.averagePrice)
        }
    }
}
