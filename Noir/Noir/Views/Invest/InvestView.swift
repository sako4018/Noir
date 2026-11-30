import SwiftUI
import SwiftData

struct InvestView: View {
    @Query private var holdings: [Holding]
    @AppStorage("hideBalances") private var hideBalances = false
    @Query private var accounts: [Account]
    @Query(sort: \Trade.date, order: .reverse) private var trades: [Trade]

    enum ListFilter: Hashable { case all, gainers, losers }
    enum ChartRange: Hashable { case day, week, month }

    @State private var filter: ListFilter = .all
    @State private var range: ChartRange = .month

    private var market: MarketSimulator { MarketSimulator.shared }
    private var cashAccount: Account? { accounts.first { $0.kind == .investing } }
    private var cash: Double { cashAccount?.balance ?? 0 }
    private var holdingsValue: Double { market.portfolioValue(holdings) }
    private var totalValue: Double { holdingsValue + cash }

    private var profit: Double {
        holdings.reduce(0) { sum, h in
            sum + h.quantity * ((market.asset(h.symbol)?.price ?? h.averagePrice) - h.averagePrice)
        }
    }

    private var chartValues: [Double] {
        let held = holdings.compactMap { h in market.asset(h.symbol).map { (h, $0) } }
        guard !held.isEmpty else { return market.asset("NDX100")?.history ?? [] }
        let count = held.map { $0.1.history.count }.min() ?? 0
        guard count > 1 else { return [] }
        return (0..<count).map { i in
            held.reduce(0) { sum, pair in
                let history = pair.1.history
                return sum + pair.0.quantity * history[history.count - count + i]
            }
        }
    }

    private var shownChartValues: [Double] {
        let all = chartValues
        switch range {
        case .day: return Array(all.suffix(30))
        case .week: return Array(all.suffix(60))
        case .month: return all
        }
    }

    private func filterTitle(_ f: ListFilter) -> String {
        switch f {
        case .all: return "Всички"
        case .gainers: return "Топ ръст"
        case .losers: return "Топ спад"
        }
    }

    private func rangeTitle(_ r: ChartRange) -> String {
        switch r {
        case .day: return "Ден"
        case .week: return "Седмица"
        case .month: return "Месец"
        }
    }

    @ViewBuilder
    private var assetLists: some View {
        FilterChips(options: [ListFilter.all, .gainers, .losers], title: filterTitle,
                    selection: $filter, accessibilityPrefix: "Филтър за акции")
        switch filter {
        case .all:
            section("Индексни фондове") {
                ForEach(market.assets.filter { $0.kind == .etf }) { asset in
                    NavigationLink(value: asset.symbol) { AssetRow(asset: asset) }
                        .buttonStyle(.plain)
                }
            }
            section("Акции") {
                ForEach(market.assets.filter { $0.kind == .stock }) { asset in
                    NavigationLink(value: asset.symbol) { AssetRow(asset: asset) }
                        .buttonStyle(.plain)
                }
            }
        case .gainers, .losers:
            let sorted = market.assets.sorted {
                filter == .gainers ? $0.changePercent > $1.changePercent : $0.changePercent < $1.changePercent
            }
            section(filter == .gainers ? "Топ ръст" : "Топ спад") {
                ForEach(sorted) { asset in
                    NavigationLink(value: asset.symbol) { AssetRow(asset: asset) }
                        .buttonStyle(.plain)
                }
            }
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                NoirColor.background.ignoresSafeArea()
                BackgroundLines().ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        header
                        PriceChart(values: shownChartValues, showsAxis: false, allowsScrub: false)
                            .frame(height: 160)
                        FilterChips(options: [ChartRange.day, .week, .month], title: rangeTitle,
                                    selection: $range, small: true, accessibilityPrefix: "Период")
                        if !holdings.isEmpty {
                            section("Моите дялове") {
                                ForEach(holdings) { holding in
                                    if let asset = market.asset(holding.symbol) {
                                        NavigationLink(value: asset.symbol) {
                                            AssetRow(asset: asset, owned: holding.quantity)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        assetLists
                        Text("Цените са симулирани")
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.textSecondary)
                            .frame(maxWidth: .infinity)
                        tradeHistory
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.bottom, 32)
                }
            }
            .navigationTitle("Акции")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        AutomationListView()
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                    }
                    .accessibilityLabel("Автоматични покупки и поръчки")
                }
            }
            .navigationDestination(for: String.self) { symbol in
                AssetDetailView(symbol: symbol)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Стойност на портфолиото")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            Text(MoneyFormat.privacy(MoneyFormat.amount(totalValue), hidden: hideBalances))
                .font(NoirFont.amount)
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text("\(MoneyFormat.privacy(MoneyFormat.signed(profit), hidden: hideBalances)) печалба/загуба")
                .font(NoirFont.body)
                .monospacedDigit()
                .foregroundStyle(profit >= 0 ? NoirColor.income : NoirColor.loss)
            Text("Налични пари: \(MoneyFormat.privacy(MoneyFormat.amount(cash), hidden: hideBalances))")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: title)
            content()
        }
    }

    private var tradeHistory: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "История на сделките")
            if trades.isEmpty {
                EmptyStateView(systemImage: "arrow.left.arrow.right", title: "Още няма сделки",
                               message: "Купи първия си дял от списъка по-горе.")
            } else {
                ForEach(trades.prefix(30)) { trade in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(trade.isBuy ? "Покупка" : "Продажба") · \(trade.symbol)")
                                .font(NoirFont.body)
                                .foregroundStyle(NoirColor.textPrimary)
                            Text("\(qty(trade.quantity)) бр. по \(MoneyFormat.amount(trade.price)) · \(trade.date.formatted(.dateTime.day().month().hour().minute().locale(Locale(identifier: "bg_BG"))))")
                                .font(NoirFont.secondary)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                        Spacer()
                        Text(trade.isBuy ? MoneyFormat.amount(-trade.total) : MoneyFormat.signed(trade.total))
                            .font(NoirFont.body)
                            .monospacedDigit()
                            .foregroundStyle(trade.isBuy ? NoirColor.textPrimary : NoirColor.income)
                    }
                    .padding(.vertical, 8)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}

func qty(_ value: Double) -> String {
    let f = NumberFormatter()
    f.locale = Locale(identifier: "bg_BG")
    f.maximumFractionDigits = 4
    return f.string(from: NSNumber(value: value)) ?? "\(value)"
}

struct AssetRow: View {
    let asset: Asset
    var owned: Double? = nil

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(asset.symbol)
                    .font(NoirFont.body.weight(.semibold))
                    .foregroundStyle(NoirColor.textPrimary)
                Text(owned.map { "\(asset.name) · \(qty($0)) бр." } ?? asset.name)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                    .lineLimit(1)
            }
            Spacer()
            Sparkline(values: asset.history)
            VStack(alignment: .trailing, spacing: 2) {
                Text(MoneyFormat.amount(asset.price))
                    .font(NoirFont.body)
                    .monospacedDigit()
                    .foregroundStyle(NoirColor.textPrimary)
                Text(MoneyFormat.percent(asset.changePercent))
                    .font(NoirFont.secondary)
                    .monospacedDigit()
                    .foregroundStyle(asset.change >= 0 ? NoirColor.income : NoirColor.loss)
            }
        }
        .frame(minHeight: 56)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    InvestView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
