import SwiftUI
import SwiftData

struct AssetDetailView: View {
    let symbol: String

    @Query private var holdings: [Holding]
    @Query private var accounts: [Account]
    @State private var period: ChartPeriod = .day
    @AppStorage("chartCandles") private var showsCandles = true
    @Query(sort: \Trade.date) private var allTrades: [Trade]
    private let store = CandleStore.shared
    @State private var tradeIsBuy: Bool?
    @State private var showRecurring = false
    @State private var showOrder = false

    private var asset: Asset? { MarketSimulator.shared.asset(symbol) }
    private var owned: Double { holdings.first { $0.symbol == symbol }?.quantity ?? 0 }

    private var trades: [Trade] { allTrades.filter { $0.symbol == symbol } }

    /// Open, high, low, volume and change for the shown period.
    private func stats(_ candles: [Candle]) -> some View {
        let open = candles.first?.open ?? 0
        let close = candles.last?.close ?? 0
        let volume = candles.reduce(0) { $0 + $1.volume }
        let change = open == 0 ? 0 : (close - open) / open * 100
        func cell(_ title: String, _ value: String) -> some View {
            HStack {
                Text(title).foregroundStyle(NoirColor.textSecondary)
                Spacer()
                Text(value).foregroundStyle(NoirColor.textPrimary).monospacedDigit()
            }
            .font(NoirFont.label)
        }
        return Grid(horizontalSpacing: 22, verticalSpacing: 8) {
            GridRow {
                cell("Отваряне", MoneyFormat.amount(open))
                cell("За периода", MoneyFormat.percent(change))
            }
            GridRow {
                cell("Най-висока", MoneyFormat.amount(candles.map(\.high).max() ?? 0))
                cell("Най-ниска", MoneyFormat.amount(candles.map(\.low).min() ?? 0))
            }
            if volume > 0 {
                GridRow {
                    cell("Обем", volume >= 1_000_000 ? (volume / 1_000_000).formatted(.number.precision(.fractionLength(1))
                                                      .locale(Locale(identifier: "bg_BG"))) + " млн."
                                                   : volume.formatted(.number.locale(Locale(identifier: "bg_BG"))))
                    cell("Свещи", "\(candles.count)")
                }
            }
        }
    }

    var body: some View {
        ZStack {
            NoirSpotlight(.market)
            if let asset {
                ScrollView {
                    VStack(spacing: 18) {
                        VStack(spacing: 2) {
                            CapsCaption(text: asset.name)
                            Text(MoneyFormat.amount(asset.price))
                                .font(.custom(NoirFont.family, size: 40, relativeTo: .largeTitle).weight(.light))
                                .monospacedDigit()
                                .foregroundStyle(NoirColor.textPrimary)
                            Text("\(MoneyFormat.signed(asset.change)) (\(MoneyFormat.percent(asset.changePercent))) днес")
                                .font(NoirFont.body)
                                .monospacedDigit()
                                .foregroundStyle(asset.change >= 0 ? NoirColor.income : NoirColor.loss)
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .combine)
                        let candles = store.candles(asset, period: period)
                        HStack {
                            Spacer()
                            NoirSegment(options: [(false, "Линия"), (true, "Свещи")], selection: $showsCandles)
                                .frame(width: 150)
                        }
                        ProChart(candles: candles, period: period,
                                 reference: period == .day ? asset.openPrice : candles.first?.open,
                                 referenceTitle: period == .day
                                    ? (MarketSimulator.shared.isLive ? "Затваряне вчера" : "Начало на деня")
                                    : "Начало на периода",
                                 trades: trades, showsCandles: showsCandles)
                        NoirSegment(options: ChartPeriod.allCases.map { ($0, $0.rawValue) }, selection: $period)
                        if candles.count > 1 { stats(candles) }
                        if !MarketSimulator.shared.isLive {
                            Text("Симулирани цени: графиката е от времето, в което приложението е отворено. Истинска история — Профил → Истински цени.")
                                .font(NoirFont.label)
                                .foregroundStyle(NoirColor.textSecondary)
                                .multilineTextAlignment(.center)
                        } else if let problem = store.problem {
                            Text(problem).font(NoirFont.label).foregroundStyle(NoirColor.loss)
                        } else if let source = store.source {
                            Text("История: \(source)")
                                .font(NoirFont.label)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                        VStack(spacing: 4) {
                            Text("Притежаваш: \(qty(owned)) бр.")
                                .font(NoirFont.body)
                                .foregroundStyle(NoirColor.textPrimary)
                            Text(MarketSimulator.shared.isLive ? (MarketSimulator.shared.isMarketOpen ? "Истински цени на живо · Finnhub" : "Борсата е затворена · последни цени") : "Цените са симулирани")
                                .font(NoirFont.label)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                        PrimaryButton(title: "Купи") { tradeIsBuy = true }
                        UnderlineAction(title: "Продай") { tradeIsBuy = false }
                        HStack(spacing: 22) {
                            UnderlineAction(title: "Автоматична покупка") { showRecurring = true }
                            UnderlineAction(title: "Поръчка при цена") { showOrder = true }
                        }
                    }
                    .padding(.horizontal, NoirLayout.screenMargin)
                    .padding(.bottom, 32)
                }
            }
        }
        .navigationTitle(symbol)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    AutomationListView()
                } label: {
                    Image(systemName: "clock.arrow.circlepath")
                }
                .accessibilityLabel("Автоматизации")
            }
        }
        .sheet(isPresented: $showRecurring) {
            AutomationRecurringSheet(symbol: symbol)
                .presentationDetents([.large])
                .presentationBackground(NoirColor.sheet)
                .presentationCornerRadius(NoirLayout.sheetRadius)
        }
        .sheet(isPresented: $showOrder) {
            AutomationOrderSheet(symbol: symbol)
                .presentationDetents([.large])
                .presentationBackground(NoirColor.sheet)
                .presentationCornerRadius(NoirLayout.sheetRadius)
        }
        .sheet(item: Binding(
            get: { tradeIsBuy.map { TradeMode(isBuy: $0) } },
            set: { tradeIsBuy = $0?.isBuy }
        )) { mode in
            TradeSheet(symbol: symbol, isBuy: mode.isBuy)
                .presentationDetents([.large])
                .presentationBackground(NoirColor.sheet)
                .presentationCornerRadius(NoirLayout.sheetRadius)
        }
    }
}

struct TradeMode: Identifiable {
    let isBuy: Bool
    var id: Bool { isBuy }
}

struct TradeSheet: View {
    let symbol: String
    let isBuy: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query private var holdings: [Holding]
    @Query private var accounts: [Account]
    @State private var text = ""
    @State private var errorText: String?
    @State private var done: String?

    private var asset: Asset? { MarketSimulator.shared.asset(symbol) }
    private var cashAccount: Account? { accounts.first { $0.kind == .investing } }
    private var owned: Double { holdings.first { $0.symbol == symbol }?.quantity ?? 0 }
    private var quantity: Double { MoneyFormat.parse(text) ?? 0 }
    private var total: Double { quantity * (asset?.price ?? 0) }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            SheetHeader(title: "\(isBuy ? "Купи" : "Продай") \(symbol)",
                        subtitle: asset.map { "Цена: \(MoneyFormat.amount($0.price))" })
            if let done {
                Text(done)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.income)
                PrimaryButton(title: "Готово") { dismiss() }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Брой дялове")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                    TextField("0", text: $text)
                        .keyboardType(.decimalPad)
                        .font(NoirFont.section)
                        .foregroundStyle(NoirColor.textPrimary)
                        .padding(.horizontal, 16)
                        .frame(height: NoirLayout.buttonHeight)
                        .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
                        .accessibilityLabel("Брой дялове")
                }
                Text("Обща цена: \(MoneyFormat.amount(total))")
                    .font(NoirFont.body)
                    .monospacedDigit()
                    .foregroundStyle(NoirColor.textPrimary)
                Text(isBuy ? "Налични пари: \(MoneyFormat.amount(cashAccount?.balance ?? 0))"
                           : "Налични дялове: \(qty(owned))")
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
                if let errorText {
                    Text(errorText)
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.loss)
                }
                PrimaryButton(title: isBuy ? "Купи" : "Продай", isEnabled: quantity > 0) { submit() }
            }
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
        .background(NoirSpotlight(.market))
        .onChange(of: text) { errorText = nil }
    }

    private func submit() {
        guard let cashAccount else {
            errorText = "Няма сметка за акции."
            return
        }
        do {
            if isBuy {
                try MarketSimulator.shared.buy(symbol, quantity: quantity, cash: cashAccount, context: context)
            } else {
                try MarketSimulator.shared.sell(symbol, quantity: quantity, cash: cashAccount, context: context)
            }
            done = "\(isBuy ? "Купи" : "Продаде") \(qty(quantity)) бр. \(symbol) за \(MoneyFormat.amount(total))."
        } catch {
            errorText = error.localizedDescription
        }
    }
}
