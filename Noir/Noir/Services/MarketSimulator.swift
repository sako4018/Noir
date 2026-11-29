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
        assets = catalog.map { symbol, name, kind, price in
            Asset(symbol: symbol, name: name, kind: kind, price: price, openPrice: price,
                  history: MarketSimulator.makeHistory(endingAt: price, kind: kind))
        }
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
        for index in assets.indices {
            // ETFs move less than single stocks.
            let volatility = assets[index].kind == .etf ? 0.0015 : 0.004
            let move = Double.random(in: -volatility...volatility) + 0.0001
            let newPrice = max(1, assets[index].price * (1 + move))
            assets[index].price = (newPrice * 100).rounded() / 100
            assets[index].history.append(assets[index].price)
            if assets[index].history.count > 120 {
                assets[index].history.removeFirst()
            }
        }
    }

    private static func makeHistory(endingAt price: Double, kind: AssetKind) -> [Double] {
        let volatility = kind == .etf ? 0.006 : 0.015
        var values = [price]
        for _ in 0..<59 {
            let previous = values[0] / (1 + Double.random(in: -volatility...volatility) + 0.0008)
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
