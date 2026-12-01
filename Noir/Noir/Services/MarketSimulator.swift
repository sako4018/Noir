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

/// The stock market of the training portfolio. Two modes:
/// - simulated: made-up prices that move randomly every few seconds;
/// - live (2026-11-30): real US prices from Finnhub, converted to EUR. Trading stays with
///   practice money either way.
@Observable
final class MarketSimulator {
    static let shared = MarketSimulator()

    private(set) var assets: [Asset]
    /// Real prices from Finnhub are on.
    private(set) var isLive = false
    /// Last problem with the live feed, shown in Акции.
    private(set) var liveProblem: String?
    private var timer: Timer?
    private var feed: FinnhubFeed?
    private var ticks = 0

    /// Real ETFs and stocks for live mode (USD on the exchange, shown in EUR).
    private static let liveCatalog: [(String, String, AssetKind)] = [
        ("SPY", "S&P 500 · SPDR ETF", .etf),
        ("QQQ", "NASDAQ 100 · Invesco ETF", .etf),
        ("VT", "Целият свят · Vanguard ETF", .etf),
        ("AAPL", "Apple", .stock),
        ("MSFT", "Microsoft", .stock),
        ("NVDA", "NVIDIA", .stock),
        ("TSLA", "Tesla", .stock),
        ("AMZN", "Amazon", .stock),
        ("GOOGL", "Alphabet (Google)", .stock),
        ("META", "Meta", .stock),
        ("NFLX", "Netflix", .stock),
        ("KO", "Coca-Cola", .stock)
    ]
    private static var usdToEur: Double { BankService.rate(from: "USD", to: "EUR") }

    var isMarketOpen: Bool { FinnhubFeed.isMarketOpen }

    private init() {
        assets = []
        if let key = MarketKeyStore.key {
            isLive = true
            assets = Self.liveAssetsFromSaved()
            startFeed(key: key)
        } else {
            assets = Self.simulatedAssets()
        }
        save()
    }

    private static func simulatedAssets() -> [Asset] {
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
        let saved = MarketSimulator.loadSaved(storageKey)
        var assets = catalog.map { symbol, name, kind, price in
            if let state = saved?.assets[symbol], let last = state.history.last {
                return Asset(symbol: symbol, name: name, kind: kind, price: last,
                             openPrice: state.openPrice, history: state.history)
            }
            return Asset(symbol: symbol, name: name, kind: kind, price: price, openPrice: price,
                         history: MarketSimulator.makeHistory(endingAt: price, kind: kind))
        }
        if let saved {
            catchUp(&assets, since: saved.savedAt)
        }
        return assets
    }

    /// Live assets with the prices remembered from last time (until fresh quotes arrive).
    private static func liveAssetsFromSaved() -> [Asset] {
        let saved = loadSaved(liveStorageKey)
        return liveCatalog.map { symbol, name, kind in
            let state = saved?.assets[symbol]
            let last = state?.history.last ?? 0
            return Asset(symbol: symbol, name: name, kind: kind, price: last,
                         openPrice: state?.openPrice ?? last, history: state?.history ?? [])
        }
    }

    // MARK: - Live prices

    /// Checks the key with one quote, saves it, and switches to real prices.
    @MainActor
    func connectLive(key: String) async throws {
        let key = key.trimmingCharacters(in: .whitespacesAndNewlines)
        _ = try await FinnhubFeed.quote("SPY", key: key)
        MarketKeyStore.save(key)
        isLive = true
        assets = Self.liveAssetsFromSaved()
        startFeed(key: key)
    }

    /// Back to made-up prices.
    @MainActor
    func disconnectLive() {
        feed?.disconnect()
        feed = nil
        MarketKeyStore.remove()
        isLive = false
        liveProblem = nil
        assets = Self.simulatedAssets()
        save()
    }

    private func startFeed(key: String) {
        let feed = FinnhubFeed(key: key)
        feed.onTrade = { [weak self] symbol, usd in self?.apply(symbol, usd: usd) }
        self.feed = feed
        Task { @MainActor in
            // Fresh quote for every symbol (12 calls, the free plan allows ~60 per minute).
            for index in assets.indices {
                do {
                    let quote = try await FinnhubFeed.quote(assets[index].symbol, key: key)
                    let price = Self.round(quote.c * Self.usdToEur)
                    assets[index].price = price
                    assets[index].openPrice = Self.round(quote.pc * Self.usdToEur)
                    if assets[index].history.isEmpty { assets[index].history = [assets[index].openPrice] }
                    assets[index].history.append(price)
                    liveProblem = nil
                } catch {
                    liveProblem = error.localizedDescription
                }
            }
            save()
            feed.connect(symbols: assets.map(\.symbol))
        }
    }

    @MainActor
    private func apply(_ symbol: String, usd: Double) {
        guard let index = assets.firstIndex(where: { $0.symbol == symbol }) else { return }
        assets[index].price = Self.round(usd * Self.usdToEur)
    }

    private static func round(_ value: Double) -> Double { (value * 100).rounded() / 100 }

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
        if isLive {
            // Real prices change by themselves; remember one point every 30 s for the charts.
            ticks += 1
            guard ticks % 15 == 0 else { return }
            for index in assets.indices where assets[index].price > 0 {
                assets[index].history.append(assets[index].price)
                if assets[index].history.count > 240 { assets[index].history.removeFirst() }
            }
            save()
            return
        }
        Self.step(&assets, scale: 1)
        save()
    }

    /// One random price move for every asset. `scale` > 1 makes a bigger move (used to
    /// cover a long time in fewer steps).
    private static func step(_ assets: inout [Asset], scale: Double) {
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
    private static let liveStorageKey = "market.live.v1"

    private static func loadSaved(_ storageKey: String) -> SavedMarket? {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else { return nil }
        return try? JSONDecoder().decode(SavedMarket.self, from: data)
    }

    private func save() {
        var state = SavedMarket(savedAt: .now, assets: [:])
        for asset in assets {
            state.assets[asset.symbol] = SavedAsset(openPrice: asset.openPrice, history: asset.history)
        }
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: isLive ? Self.liveStorageKey : Self.storageKey)
        }
    }

    /// Moves prices as if the market kept running while the app was closed.
    /// Long gaps are covered in at most 120 bigger steps.
    private static func catchUp(_ assets: inout [Asset], since savedAt: Date) {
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
        for _ in 0..<steps { step(&assets, scale: scale) }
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
