import Foundation
import SwiftData

/// What an account is used for.
enum AccountKind: String, Codable, CaseIterable {
    case main       // everyday account
    case savings    // savings account
    case investing  // virtual cash for the stock simulator
    case currency   // foreign currency account (USD, GBP)
}

@Model
final class Account {
    var id: UUID
    var name: String
    var kindRaw: String
    var currency: String   // "EUR", "USD", "GBP"
    var balance: Double

    var kind: AccountKind {
        get { AccountKind(rawValue: kindRaw) ?? .main }
        set { kindRaw = newValue.rawValue }
    }

    init(name: String, kind: AccountKind, currency: String = "EUR", balance: Double) {
        self.id = UUID()
        self.name = name
        self.kindRaw = kind.rawValue
        self.currency = currency
        self.balance = balance
    }
}

/// Spending / income categories with a Bulgarian title and an SF Symbol.
enum TransactionCategory: String, Codable, CaseIterable {
    case shopping, food, transport, bills, entertainment, health, income, transfer, investing, other

    var title: String {
        switch self {
        case .shopping: return "Пазаруване"
        case .food: return "Храна"
        case .transport: return "Транспорт"
        case .bills: return "Сметки"
        case .entertainment: return "Забавления"
        case .health: return "Здраве"
        case .income: return "Доход"
        case .transfer: return "Превод"
        case .investing: return "Инвестиции"
        case .other: return "Друго"
        }
    }

    var symbol: String {
        switch self {
        case .shopping: return "bag"
        case .food: return "fork.knife"
        case .transport: return "car"
        case .bills: return "doc.text"
        case .entertainment: return "film"
        case .health: return "cross.case"
        case .income: return "banknote"
        case .transfer: return "arrow.left.arrow.right"
        case .investing: return "chart.line.uptrend.xyaxis"
        case .other: return "ellipsis.circle"
        }
    }
}

@Model
final class Transaction {
    var id: UUID
    var title: String
    var categoryRaw: String
    /// Negative = money out, positive = money in. In the account's currency.
    var amount: Double
    var currency: String
    var date: Date
    var note: String
    var accountID: UUID

    var category: TransactionCategory {
        get { TransactionCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    init(title: String, category: TransactionCategory, amount: Double, currency: String = "EUR",
         date: Date = .now, note: String = "", accountID: UUID) {
        self.id = UUID()
        self.title = title
        self.categoryRaw = category.rawValue
        self.amount = amount
        self.currency = currency
        self.date = date
        self.note = note
        self.accountID = accountID
    }
}

@Model
final class Card {
    var id: UUID
    var name: String
    var last4: String
    var expiry: String
    var isVirtual: Bool
    var isFrozen: Bool
    var monthlyLimit: Double
    var spentThisMonth: Double

    init(name: String, last4: String, expiry: String, isVirtual: Bool,
         monthlyLimit: Double, spentThisMonth: Double = 0) {
        self.id = UUID()
        self.name = name
        self.last4 = last4
        self.expiry = expiry
        self.isVirtual = isVirtual
        self.isFrozen = false
        self.monthlyLimit = monthlyLimit
        self.spentThisMonth = spentThisMonth
    }
}

@Model
final class Budget {
    var id: UUID
    var categoryRaw: String
    var monthlyLimit: Double

    var category: TransactionCategory {
        get { TransactionCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    init(category: TransactionCategory, monthlyLimit: Double) {
        self.id = UUID()
        self.categoryRaw = category.rawValue
        self.monthlyLimit = monthlyLimit
    }
}

@Model
final class SavingsGoal {
    var id: UUID
    var title: String
    var symbol: String
    var target: Double
    var saved: Double

    init(title: String, symbol: String, target: Double, saved: Double) {
        self.id = UUID()
        self.title = title
        self.symbol = symbol
        self.target = target
        self.saved = saved
    }
}

@Model
final class AppNotification {
    var id: UUID
    var title: String
    var message: String
    var date: Date
    var isRead: Bool

    init(title: String, message: String, date: Date = .now) {
        self.id = UUID()
        self.title = title
        self.message = message
        self.date = date
        self.isRead = false
    }
}
