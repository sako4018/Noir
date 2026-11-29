import Foundation
import SwiftData

enum BankError: LocalizedError {
    case invalidAmount
    case insufficientFunds
    case missingRecipient
    case sameAccount

    var errorDescription: String? {
        switch self {
        case .invalidAmount: return "Въведи сума, по-голяма от нула."
        case .insufficientFunds: return "Нямаш достатъчно пари в тази сметка."
        case .missingRecipient: return "Въведи на кого изпращаш."
        case .sameAccount: return "Избери две различни сметки."
        }
    }
}

/// Simulated banking operations. Nothing here touches real money.
enum BankService {
    /// Fixed simulated exchange rates: how many units of the currency 1 EUR buys.
    static let ratesPerEUR: [String: Double] = ["EUR": 1.0, "USD": 1.08, "GBP": 0.85, "BGN": 1.95583]

    static func rate(from: String, to: String) -> Double {
        let fromRate = ratesPerEUR[from] ?? 1
        let toRate = ratesPerEUR[to] ?? 1
        return toRate / fromRate
    }

    static func send(_ amount: Double, to recipient: String, from account: Account,
                     note: String = "", context: ModelContext) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard !recipient.trimmingCharacters(in: .whitespaces).isEmpty else { throw BankError.missingRecipient }
        guard account.balance >= amount else { throw BankError.insufficientFunds }
        account.balance -= amount
        context.insert(Transaction(title: recipient, category: .transfer, amount: -amount,
                                   currency: account.currency, note: note, accountID: account.id))
        try context.save()
    }

    static func receive(_ amount: Double, from sender: String, to account: Account,
                        context: ModelContext) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        account.balance += amount
        context.insert(Transaction(title: sender.isEmpty ? "Входящ превод" : sender, category: .income,
                                   amount: amount, currency: account.currency, accountID: account.id))
        try context.save()
    }

    static func addMoney(_ amount: Double, to account: Account, context: ModelContext) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        account.balance += amount
        context.insert(Transaction(title: "Добавени пари", category: .income, amount: amount,
                                   currency: account.currency, accountID: account.id))
        try context.save()
    }

    /// Moves money between two of the user's accounts, converting currency if needed.
    static func exchange(_ amount: Double, from source: Account, to target: Account,
                         context: ModelContext) throws {
        guard amount > 0 else { throw BankError.invalidAmount }
        guard source.id != target.id else { throw BankError.sameAccount }
        guard source.balance >= amount else { throw BankError.insufficientFunds }
        let converted = amount * rate(from: source.currency, to: target.currency)
        source.balance -= amount
        target.balance += converted
        context.insert(Transaction(title: "Към \(target.name)", category: .transfer, amount: -amount,
                                   currency: source.currency, accountID: source.id))
        context.insert(Transaction(title: "От \(source.name)", category: .transfer, amount: converted,
                                   currency: target.currency, accountID: target.id))
        try context.save()
    }

    /// The user types how much money they have (onboarding or Profile). Overwrites the balance.
    static func setBalance(_ amount: Double, of account: Account, context: ModelContext) throws {
        guard amount >= 0 else { throw BankError.invalidAmount }
        account.balance = amount
        try context.save()
    }
}
