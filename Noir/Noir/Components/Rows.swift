import SwiftUI

/// One line in a transaction list: icon tile, title + category, amount + date.
struct TransactionRow: View {
    let transaction: Transaction

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: transaction.category.symbol)
                .font(.system(size: 20))
                .foregroundStyle(NoirColor.textPrimary)
                .frame(width: 52, height: 52)
                .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .lineLimit(1)
                Text(transaction.category.title)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(transaction.amount > 0
                     ? MoneyFormat.signed(transaction.amount, currency: transaction.currency)
                     : MoneyFormat.amount(transaction.amount, currency: transaction.currency))
                    .font(NoirFont.body)
                    .monospacedDigit()
                    .foregroundStyle(transaction.amount > 0 ? NoirColor.income : NoirColor.textPrimary)
                Text(transaction.date.formatted(.relative(presentation: .named).locale(Locale(identifier: "bg_BG"))))
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }
        }
        .frame(minHeight: 64)
        .accessibilityElement(children: .combine)
    }
}

/// Section title with an optional trailing button ("Виж всички").
struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(NoirFont.section)
                .foregroundStyle(NoirColor.textPrimary)
            Spacer()
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }
        }
    }
}

/// Shown when a list has nothing in it.
struct EmptyStateView: View {
    let systemImage: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: systemImage)
                .font(.system(size: 32))
                .foregroundStyle(NoirColor.textSecondary)
            Text(title)
                .font(NoirFont.body.weight(.semibold))
                .foregroundStyle(NoirColor.textPrimary)
            Text(message)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }
}
