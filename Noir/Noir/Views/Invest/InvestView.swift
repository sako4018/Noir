import SwiftUI
import SwiftData

struct InvestView: View {
    @Query private var holdings: [Holding]
    @AppStorage("hideBalances") private var hideBalances = false
    @Query private var accounts: [Account]

    enum ListFilter: Hashable { case all, gainers, losers }
    enum ChartRange: Hashable { case day, week, month }

    @State private var filter: ListFilter = .all
    @State private var range: ChartRange = .month
    /// Debug/screenshots: `-openSymbol SPY` opens that stock.
    @State private var path: [String] = UserDefaults.standard.string(forKey: "openSymbol").map { [$0] } ?? []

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
        guard !held.isEmpty else { return (market.assets.first { $0.kind == .etf })?.history ?? [] }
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

    private var dayChange: Double {
        holdings.reduce(0) { sum, h in sum + h.quantity * (market.asset(h.symbol)?.change ?? 0) }
    }

    private func assetLink(_ asset: Asset, owned: Double? = nil) -> some View {
        NavigationLink(value: asset.symbol) { AssetRow(asset: asset, owned: owned) }
            .buttonStyle(.plain)
    }

    @ViewBuilder
    private var assetLists: some View {
        switch filter {
        case .all:
            if !holdings.isEmpty {
                section("Мои дялове") {
                    ForEach(holdings) { holding in
                        if let asset = market.asset(holding.symbol) {
                            assetLink(asset, owned: holding.quantity)
                        }
                    }
                }
            }
            section("Индексни фондове") {
                ForEach(market.assets.filter { $0.kind == .etf }) { assetLink($0) }
            }
            section("Акции") {
                ForEach(market.assets.filter { $0.kind == .stock }) { assetLink($0) }
            }
        case .gainers, .losers:
            let sorted = market.assets.sorted {
                filter == .gainers ? $0.changePercent > $1.changePercent : $0.changePercent < $1.changePercent
            }
            section(filter == .gainers ? "Топ ръст" : "Топ спад") {
                ForEach(sorted) { assetLink($0) }
            }
        }
        Text(MarketSimulator.shared.isLive ? (MarketSimulator.shared.isMarketOpen ? "Истински цени на живо · Finnhub" : "Борсата е затворена · последни цени") : "Цените са симулирани")
            .font(NoirFont.label)
            .foregroundStyle(NoirColor.textSecondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 16)
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                NoirSpotlight(.market)
                ScrollView {
                    VStack(spacing: 0) {
                        header
                        PriceChart(values: shownChartValues, showsAxis: false, allowsScrub: false)
                            .frame(height: 110)
                            .padding(.top, 12)
                        NoirSegment(options: [ChartRange.day, .week, .month].map { ($0, rangeTitle($0)) },
                                    selection: $range)
                            .padding(.horizontal, 40)
                            .padding(.top, 4)
                        // Switcher variant C (2026-11-30) instead of the pull-up drawer.
                        NoirSegment(options: [(ListFilter.all, filterTitle(.all)),
                                              (.gainers, filterTitle(.gainers)),
                                              (.losers, filterTitle(.losers))],
                                    selection: $filter)
                            .padding(.top, 24)
                        VStack(alignment: .leading, spacing: 8) {
                            assetLists
                        }
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.bottom, 110)   // floating tab bar
                }
                .scrollIndicators(.hidden)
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
        VStack(spacing: 2) {
            CapsCaption(text: "Портфейл · тренировка")
            Text(MoneyFormat.privacy(MoneyFormat.amount(totalValue), hidden: hideBalances))
                .font(.custom(NoirFont.family, size: 40, relativeTo: .largeTitle).weight(.light))
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text("\(MoneyFormat.privacy(MoneyFormat.signed(dayChange), hidden: hideBalances)) днес")
                .font(NoirFont.body)
                .monospacedDigit()
                .foregroundStyle(dayChange >= 0 ? NoirColor.income : NoirColor.loss)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            CapsCaption(text: title)
                .padding(.top, 12)
            content()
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
