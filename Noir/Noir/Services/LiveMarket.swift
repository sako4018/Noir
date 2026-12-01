import Foundation
import Security

/// API keys (Finnhub for live prices, Twelve Data for chart history), kept only in this
/// phone's Keychain — never in the code or on GitHub.
enum MarketKeyStore {
    private static func query(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "com.sako4018.Noir",
         kSecAttrAccount as String: account]
    }

    private static func read(_ account: String) -> String? {
        var q = query(account)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data, let text = String(data: data, encoding: .utf8),
              !text.isEmpty else { return nil }
        return text
    }

    private static func write(_ value: String, _ account: String) {
        SecItemDelete(query(account) as CFDictionary)
        var q = query(account)
        q[kSecValueData as String] = Data(value.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(q as CFDictionary, nil)
    }

    /// Finnhub (live prices).
    static var key: String? { read("finnhub.key") }
    static func save(_ key: String) { write(key, "finnhub.key") }
    static func remove() { SecItemDelete(query("finnhub.key") as CFDictionary) }

    /// Twelve Data (chart history).
    static var historyKey: String? { read("twelvedata.key") }
    static func saveHistoryKey(_ key: String) { write(key, "twelvedata.key") }
    static func removeHistoryKey() { SecItemDelete(query("twelvedata.key") as CFDictionary) }
}

/// Real US market prices from Finnhub (free plan): one quote per symbol at start, then live
/// trades over a WebSocket. Prices are in USD.
final class FinnhubFeed: NSObject, URLSessionWebSocketDelegate {
    struct Quote: Decodable {
        let c: Double    // current
        let pc: Double   // previous close
    }

    enum FeedError: LocalizedError {
        case badKey, network
        var errorDescription: String? {
            switch self {
            case .badKey: return "Ключът не става. Провери го във Finnhub."
            case .network: return "Няма връзка с Finnhub."
            }
        }
    }

    private let key: String
    private var socket: URLSessionWebSocketTask?
    private lazy var session = URLSession(configuration: .default, delegate: self, delegateQueue: nil)
    /// Called on the main actor with (symbol, USD price) for every live trade.
    var onTrade: (@MainActor (String, Double) -> Void)?

    init(key: String) { self.key = key }

    static func quote(_ symbol: String, key: String) async throws -> Quote {
        var url = URLComponents(string: "https://finnhub.io/api/v1/quote")!
        url.queryItems = [URLQueryItem(name: "symbol", value: symbol), URLQueryItem(name: "token", value: key)]
        guard let (data, response) = try? await URLSession.shared.data(from: url.url!) else { throw FeedError.network }
        if let http = response as? HTTPURLResponse, http.statusCode == 401 || http.statusCode == 403 {
            throw FeedError.badKey
        }
        guard let quote = try? JSONDecoder().decode(Quote.self, from: data), quote.c > 0 else { throw FeedError.badKey }
        return quote
    }

    func connect(symbols: [String]) {
        socket?.cancel(with: .goingAway, reason: nil)
        let task = session.webSocketTask(with: URL(string: "wss://ws.finnhub.io?token=\(key)")!)
        socket = task
        task.resume()
        for symbol in symbols {
            task.send(.string(#"{"type":"subscribe","symbol":"\#(symbol)"}"#)) { _ in }
        }
        receive()
    }

    func disconnect() {
        socket?.cancel(with: .goingAway, reason: nil)
        socket = nil
    }

    private struct Message: Decodable {
        struct Trade: Decodable { let p: Double; let s: String }
        let type: String
        let data: [Trade]?
    }

    private func receive() {
        socket?.receive { [weak self] result in
            guard let self else { return }
            if case .success(let message) = result {
                var data: Data?
                switch message {
                case .string(let text): data = Data(text.utf8)
                case .data(let raw): data = raw
                @unknown default: break
                }
                if let data, let decoded = try? JSONDecoder().decode(Message.self, from: data),
                   decoded.type == "trade", let trades = decoded.data {
                    // Only the last trade per symbol matters.
                    var last: [String: Double] = [:]
                    for trade in trades { last[trade.s] = trade.p }
                    Task { @MainActor in
                        for (symbol, price) in last { self.onTrade?(symbol, price) }
                    }
                }
                self.receive()
            }
        }
    }

    /// US stock market hours, New York time, Mon–Fri 9:30–16:00 (holidays not included).
    static var isMarketOpen: Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        let now = Date.now
        let weekday = calendar.component(.weekday, from: now)
        guard (2...6).contains(weekday) else { return false }
        let minutes = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        return minutes >= 9 * 60 + 30 && minutes < 16 * 60
    }
}
