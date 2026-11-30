import Foundation

/// Bulgarian money formatting: "12 480,50 €", "−129,00 €", "+3 450,00 €".
enum MoneyFormat {
    private static func formatter(currency: String) -> NumberFormatter {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "bg_BG")
        f.numberStyle = .currency
        f.currencyCode = currency
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }

    /// 12480.5 -> "12 480,50 €"
    static func amount(_ value: Double, currency: String = "EUR") -> String {
        formatter(currency: currency).string(from: NSNumber(value: abs(value))).map { value < 0 ? "−" + $0 : $0 } ?? ""
    }

    /// Always shows a sign: "+3 450,00 €" / "−18,40 €".
    static func signed(_ value: Double, currency: String = "EUR") -> String {
        let text = formatter(currency: currency).string(from: NSNumber(value: abs(value))) ?? ""
        return (value < 0 ? "−" : "+") + text
    }

    /// "Hide my money" mode (approved 2026-11-30): shows dots instead of the amount.
    /// The switch is stored in UserDefaults key `hideBalances` (eye button on Home).
    static func privacy(_ text: String, hidden: Bool) -> String {
        hidden ? "•••• €" : text
    }

    /// 2.345 -> "+2,35 %"
    static func percent(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "bg_BG")
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        let text = f.string(from: NSNumber(value: abs(value))) ?? ""
        return (value < 0 ? "−" : "+") + text + " %"
    }

    /// Parses what the user typed ("1 250,50", "1250.5") into a number. Returns nil if invalid.
    static func parse(_ text: String) -> Double? {
        let cleaned = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: "\u{00A0}", with: "")
            .replacingOccurrences(of: "€", with: "")
            .replacingOccurrences(of: ",", with: ".")
        return Double(cleaned)
    }
}
