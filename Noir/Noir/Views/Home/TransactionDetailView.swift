import SwiftUI
import SwiftData

/// Details of one transaction.
struct TransactionDetailView: View {
    let transaction: Transaction
    @Query private var accounts: [Account]

    private var accountName: String {
        accounts.first { $0.id == transaction.accountID }?.name ?? "—"
    }

    var body: some View {
        ZStack {
            NoirColor.background.ignoresSafeArea()
            BackgroundLines().ignoresSafeArea()
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 12) {
                        Image(systemName: transaction.category.symbol)
                            .font(.system(size: 28))
                            .foregroundStyle(NoirColor.textPrimary)
                            .frame(width: 72, height: 72)
                            .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                        Text(transaction.title)
                            .font(NoirFont.section)
                            .foregroundStyle(NoirColor.textPrimary)
                        Text(transaction.amount > 0
                             ? MoneyFormat.signed(transaction.amount, currency: transaction.currency)
                             : MoneyFormat.amount(transaction.amount, currency: transaction.currency))
                            .font(NoirFont.amount)
                            .monospacedDigit()
                            .foregroundStyle(transaction.amount > 0 ? NoirColor.income : NoirColor.textPrimary)
                    }
                    .frame(maxWidth: .infinity)

                    SurfaceCard {
                        row("Категория", transaction.category.title)
                        row("Дата", transaction.date.formatted(.dateTime.day().month(.wide).year().hour().minute().locale(Locale(identifier: "bg_BG"))))
                        row("Сметка", accountName)
                        if !transaction.note.isEmpty {
                            row("Бележка", transaction.note)
                        }
                    }
                }
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.top, 20)
                .padding(.bottom, 110)
            }
        }
        .navigationTitle("Движение")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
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
    }
}
