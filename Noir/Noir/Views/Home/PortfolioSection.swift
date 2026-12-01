import SwiftUI
import SwiftData

/// "Портфейл" part of Home (switcher variant C, 2026-11-30): total and all holdings;
/// tap a row to open the Акции tab.
struct PortfolioSection: View {
    var onOpenInvest: () -> Void

    @Query private var holdings: [Holding]
    @Query private var accounts: [Account]
    @AppStorage("hideBalances") private var hideBalances = false
    private let market = MarketSimulator.shared

    private var cash: Double { accounts.first { $0.kind == .investing }?.balance ?? 0 }
    private var holdingsValue: Double { market.portfolioValue(holdings) }
    private var todayChange: Double {
        holdings.reduce(0) { sum, holding in
            guard let asset = market.asset(holding.symbol) else { return sum }
            return sum + holding.quantity * (asset.price - asset.openPrice)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("ПОРТФЕЙЛ · ТРЕНИРОВКА")
                    .foregroundStyle(NoirColor.textSecondary)
                Spacer()
                if !holdings.isEmpty {
                    Text("\(MoneyFormat.privacy(MoneyFormat.signed(todayChange), hidden: hideBalances)) ДНЕС")
                        .foregroundStyle(hideBalances ? NoirColor.textSecondary
                                         : (todayChange >= 0 ? NoirColor.income : NoirColor.loss))
                }
            }
            .font(NoirFont.label)
            .tracking(1.6)

            Text(MoneyFormat.privacy(MoneyFormat.amount(holdingsValue + cash), hidden: hideBalances))
                .font(.custom(NoirFont.family, size: 30, relativeTo: .title).weight(.light))
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
                .contentTransition(.numericText())
                .padding(.top, 2)
                .padding(.bottom, 6)

            if holdings.isEmpty {
                Button(action: onOpenInvest) {
                    Text("Още нямаш акции. Купи първата →")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textPrimary)
                        .underline()
                }
                .padding(.top, 6)
            } else {
                ForEach(holdings.sorted { value(of: $0) > value(of: $1) }) { holding in
                    Button(action: onOpenInvest) { row(holding) }
                        .buttonStyle(.plain)
                    Divider().overlay(NoirColor.divider)
                }
            }
        }
    }

    private func value(of holding: Holding) -> Double {
        holding.quantity * (market.asset(holding.symbol)?.price ?? holding.averagePrice)
    }

    private func row(_ holding: Holding) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(holding.symbol)
                    .font(NoirFont.body.weight(.semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                Text("\(holding.quantity.formatted(.number.precision(.fractionLength(0...4)))) дяла")
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            Spacer()
            Sparkline(values: market.asset(holding.symbol)?.history ?? [])
                .frame(width: 64, height: 22)
            Text(MoneyFormat.privacy(MoneyFormat.amount(value(of: holding)), hidden: hideBalances))
                .font(NoirFont.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
                .frame(minWidth: 90, alignment: .trailing)
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityHint("Отваря Акции")
    }
}
