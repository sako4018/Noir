import Foundation
import Observation

/// One bar of a chart: open, high, low, close and volume for a period (prices in EUR).
struct Candle: Codable, Hashable {
    let time: Date
    let open: Double
    let high: Double
    let low: Double
    let close: Double
    let volume: Double
}

/// Chart periods (approved 2026-11-30: candles + volume + the user's trades).
enum ChartPeriod: String, CaseIterable, Identifiable {
    case day = "1Д", week = "1С", month = "1М", quarter = "3М", year = "1Г", all = "Всичко"
    var id: String { rawValue }

    /// Twelve Data interval and number of bars.
    var request: (interval: String, size: Int) {
        switch self {
        case .day: return ("5min", 78)
        case .week: return ("30min", 65)
        case .month: return ("1day", 22)
        case .quarter: return ("1day", 66)
        case .year: return ("1week", 52)
        case .all: return ("1month", 120)
        }
    }

    /// How long a downloaded history stays fresh.
    var maxAge: TimeInterval {
        switch self {
        case .day: return 5 * 60
        case .week: return 30 * 60
        default: return 12 * 3600
        }
    }

    var isIntraday: Bool { self == .day || self == .week }
}

/// Chart history. With a Twelve Data key: real bars for every period, cached on the phone and
/// fetched slowly (the free plan allows 8 requests a minute). Without a key: bars built from the
/// prices the app has seen (live or simulated), so only the recent past is real.
@Observable
final class CandleStore {
    static let shared = CandleStore()

    private(set) var cache: [String: [Candle]] = [:]
    private(set) var loading: Set<String> = []
    private(set) var problem: String?
    private var lastRequest = Date.distantPast
    private var fetchedAt: [String: Date] = [:]

    var hasHistoryKey: Bool { MarketKeyStore.historyKey != nil }
    /// Where the real history comes from, for the small note under the chart.
    private(set) var source: String?

    private static func cacheKey(_ symbol: String, _ period: ChartPeriod) -> String { "\(symbol)|\(period.rawValue)" }

    private static var folder: URL {
        let url = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("candles", isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private struct Saved: Codable { let fetchedAt: Date; let candles: [Candle] }

    /// Bars for a symbol and period. Starts a download if needed (the view updates when it lands).
    @MainActor
    func candles(_ asset: Asset, period: ChartPeriod) -> [Candle] {
        guard MarketSimulator.shared.isLive else {
            return Self.fromHistory(asset, period: period)
        }
        let key = MarketKeyStore.historyKey
        let id = Self.cacheKey(asset.symbol, period)
        if cache[id] == nil, let saved = loadFromDisk(id) {
            cache[id] = saved.candles
            fetchedAt[id] = saved.fetchedAt
        }
        let fresh = (fetchedAt[id].map { Date.now.timeIntervalSince($0) < period.maxAge }) ?? false
        if !fresh && !loading.contains(id) {
            loading.insert(id)
            Task { await fetch(asset.symbol, period: period, key: key, id: id) }
        }
        return cache[id] ?? Self.fromHistory(asset, period: period)
    }

    @MainActor
    private func fetch(_ symbol: String, period: ChartPeriod, key: String?, id: String) async {
        defer { loading.remove(id) }
        // Be gentle with the free services: one request at a time, a short pause between them.
        let wait = 0.6 - Date.now.timeIntervalSince(lastRequest)
        if wait > 0 { try? await Task.sleep(for: .seconds(wait)) }
        lastRequest = .now
        do {
            let candles: [Candle]
            // Yahoo Finance first (same source as yfinance in stock-prediction, no key);
            // Twelve Data only as a backup when a key was added.
            if let yahoo = try? await Self.downloadYahoo(symbol, period: period), yahoo.count > 1 {
                candles = yahoo
                source = "Yahoo Finance"
            } else if let key {
                try? await Task.sleep(for: .seconds(7.6))
                candles = try await Self.download(symbol, period: period, key: key)
                source = "Twelve Data"
            } else {
                throw HistoryError.network
            }
            cache[id] = candles
            fetchedAt[id] = .now
            problem = nil
            if let data = try? JSONEncoder().encode(Saved(fetchedAt: .now, candles: candles)) {
                try? data.write(to: Self.folder.appendingPathComponent(id.replacingOccurrences(of: "|", with: "_") + ".json"))
            }
        } catch {
            problem = error.localizedDescription
            fetchedAt[id] = .now.addingTimeInterval(-period.maxAge + 60)   // try again in a minute
        }
    }

    private func loadFromDisk(_ id: String) -> Saved? {
        let url = Self.folder.appendingPathComponent(id.replacingOccurrences(of: "|", with: "_") + ".json")
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Saved.self, from: data)
    }

    enum HistoryError: LocalizedError {
        case badKey(String), network
        var errorDescription: String? {
            switch self {
            case .badKey(let message): return "Twelve Data: \(message)"
            case .network: return "Няма връзка с Twelve Data."
            }
        }
    }

    private struct Response: Decodable {
        struct Value: Decodable {
            let datetime: String
            let open, high, low, close: String
            let volume: String?
        }
        let status: String?
        let message: String?
        let values: [Value]?
    }

    static func download(_ symbol: String, period: ChartPeriod, key: String) async throws -> [Candle] {
        var url = URLComponents(string: "https://api.twelvedata.com/time_series")!
        url.queryItems = [
            URLQueryItem(name: "symbol", value: symbol),
            URLQueryItem(name: "interval", value: period.request.interval),
            URLQueryItem(name: "outputsize", value: String(period.request.size)),
            URLQueryItem(name: "apikey", value: key)
        ]
        guard let (data, _) = try? await URLSession.shared.data(from: url.url!) else { throw HistoryError.network }
        let response = try JSONDecoder().decode(Response.self, from: data)
        guard response.status != "error", let values = response.values else {
            throw HistoryError.badKey(response.message ?? "неизвестна грешка")
        }
        let rate = BankService.rate(from: "USD", to: "EUR")
        let format = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.timeZone = TimeZone(identifier: "America/New_York")
        return values.reversed().compactMap { v in
            format.dateFormat = v.datetime.count > 10 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd"
            guard let time = format.date(from: v.datetime),
                  let o = Double(v.open), let h = Double(v.high),
                  let l = Double(v.low), let c = Double(v.close) else { return nil }
            return Candle(time: time, open: o * rate, high: h * rate, low: l * rate, close: c * rate,
                          volume: Double(v.volume ?? "") ?? 0)
        }
    }

    private struct YahooResponse: Decodable {
        struct Chart: Decodable { let result: [Result]? }
        struct Result: Decodable {
            let timestamp: [Double]?
            let indicators: Indicators
        }
        struct Indicators: Decodable { let quote: [Quote] }
        struct Quote: Decodable {
            let open, high, low, close: [Double?]?
            let volume: [Double?]?
        }
        let chart: Chart
    }

    /// Yahoo Finance chart data (unofficial but free and without a key; what yfinance uses).
    static func downloadYahoo(_ symbol: String, period: ChartPeriod) async throws -> [Candle] {
        let (range, interval): (String, String) = {
            switch period {
            case .day: return ("1d", "5m")
            case .week: return ("5d", "30m")
            case .month: return ("1mo", "1d")
            case .quarter: return ("3mo", "1d")
            case .year: return ("1y", "1wk")
            case .all: return ("max", "1mo")
            }
        }()
        var url = URLComponents(string: "https://query1.finance.yahoo.com/v8/finance/chart/\(symbol)")!
        url.queryItems = [URLQueryItem(name: "range", value: range), URLQueryItem(name: "interval", value: interval)]
        var request = URLRequest(url: url.url!)
        request.setValue("Mozilla/5.0", forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: request) else { throw HistoryError.network }
        guard let result = try JSONDecoder().decode(YahooResponse.self, from: data).chart.result?.first,
              let times = result.timestamp, let q = result.indicators.quote.first else { throw HistoryError.network }
        let rate = BankService.rate(from: "USD", to: "EUR")
        return times.indices.compactMap { i in
            guard let o = q.open?[i] ?? nil, let h = q.high?[i] ?? nil,
                  let l = q.low?[i] ?? nil, let c = q.close?[i] ?? nil else { return nil }
            return Candle(time: Date(timeIntervalSince1970: times[i]), open: o * rate, high: h * rate,
                          low: l * rate, close: c * rate, volume: (q.volume?[i] ?? nil) ?? 0)
        }
    }

    /// Bars made from the prices the app has seen (no volume). Simulated: one point every 2 s;
    /// live: one point every 30 s.
    static func fromHistory(_ asset: Asset, period: ChartPeriod) -> [Candle] {
        let points = asset.history + [asset.price]
        guard points.count > 1 else { return [] }
        let step: TimeInterval = MarketSimulator.shared.isLive ? 30 : 2
        let wanted: Int
        switch period {
        case .day: wanted = 30
        case .week: wanted = 40
        default: wanted = 48
        }
        let perBar = max(1, points.count / wanted)
        var bars: [Candle] = []
        var index = 0
        while index < points.count {
            let chunk = Array(points[index..<min(index + perBar + 1, points.count)])
            let time = Date.now.addingTimeInterval(-Double(points.count - index) * step)
            bars.append(Candle(time: time, open: chunk.first!, high: chunk.max()!, low: chunk.min()!,
                               close: chunk.last!, volume: 0))
            index += perBar
        }
        return bars
    }
}
