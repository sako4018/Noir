import SwiftUI
import SwiftData

/// Details of one transaction ("Предмет" look).
struct TransactionDetailView: View {
    let transaction: Transaction
    @Query private var accounts: [Account]
    @AppStorage("hideBalances") private var hideBalances = false

    private var accountName: String {
        accounts.first { $0.id == transaction.accountID }?.name ?? "—"
    }

    private var amountText: String {
        MoneyFormat.privacy(transaction.amount > 0
                            ? MoneyFormat.signed(transaction.amount, currency: transaction.currency)
                            : MoneyFormat.amount(transaction.amount, currency: transaction.currency),
                            hidden: hideBalances)
    }

    var body: some View {
        ZStack {
            NoirSpotlight(.quiet)
            ScrollView {
                VStack(spacing: 0) {
                    MetalMonogram(letter: transaction.title, size: 72)
                        .padding(.top, 20)
                    Text(transaction.title)
                        .font(NoirFont.section)
                        .foregroundStyle(NoirColor.textPrimary)
                        .padding(.top, 12)
                    Text(amountText)
                        .font(.custom(NoirFont.family, size: 40, relativeTo: .largeTitle).weight(.light))
                        .monospacedDigit()
                        .foregroundStyle(transaction.amount > 0 && !hideBalances ? NoirColor.income : NoirColor.textPrimary)
                        .padding(.top, 4)
                        .padding(.bottom, 24)

                    Divider().overlay(NoirColor.divider)
                    row("Категория", transaction.category.title)
                    row("Дата", transaction.date.formatted(.dateTime.day().month(.wide).year().hour().minute().locale(Locale(identifier: "bg_BG"))))
                    row("Сметка", accountName)
                    if !transaction.note.isEmpty {
                        row("Бележка", transaction.note)
                    }
                }
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.bottom, 110)
            }
        }
        .navigationTitle("Движение")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                Spacer()
                Text(value)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 14)
            Divider().overlay(NoirColor.divider)
        }
        .accessibilityElement(children: .combine)
    }
}
