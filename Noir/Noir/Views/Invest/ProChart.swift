import SwiftUI
import Charts

/// Professional chart (approved 2026-11-30, variant B+C): candles or a precise line, volume
/// underneath, price axis on the right, time axis, dashed reference line (previous close),
/// the user's own buys (К) and sells (П), and a crosshair with price and time while touching.
struct ProChart: View {
    let candles: [Candle]
    let period: ChartPeriod
    /// Dashed line, e.g. yesterday's close for 1Д.
    let reference: Double?
    let referenceTitle: String
    let trades: [Trade]
    var showsCandles: Bool

    /// Finger position on the x axis; rounded to the nearest bar.
    @State private var selectedX: Double?
    private var selected: Int? {
        guard let selectedX, !candles.isEmpty else { return nil }
        return min(max(Int(selectedX.rounded()), 0), candles.count - 1)
    }

    private var lows: Double { min(candles.map(\.low).min() ?? 0, reference ?? .infinity) }
    private var highs: Double { max(candles.map(\.high).max() ?? 1, reference ?? -.infinity) }
    private var padding: Double { max((highs - lows) * 0.08, 0.01) }
    private var lower: Double { lows - padding }
    private var upper: Double { highs + padding }
    private var hasVolume: Bool { candles.contains { $0.volume > 0 } }

    private var trendUp: Bool {
        guard let last = candles.last else { return true }
        return last.close >= (reference ?? candles.first?.open ?? last.close)
    }
    private var trendColor: Color { trendUp ? NoirColor.income : NoirColor.loss }

    private func color(_ c: Candle) -> Color { c.close >= c.open ? NoirColor.income : NoirColor.loss }

    private struct Mark: Identifiable { let id: UUID; let index: Int; let price: Double; let isBuy: Bool }

    /// The user's trades placed on the nearest bar.
    private var marks: [Mark] {
        guard let first = candles.first?.time, let last = candles.last?.time, candles.count > 1 else { return [] }
        let barLength = last.timeIntervalSince(first) / Double(candles.count - 1)
        return trades.compactMap { trade in
            guard trade.date >= first.addingTimeInterval(-barLength / 2),
                  trade.date <= last.addingTimeInterval(barLength) else { return nil }
            let index = candles.indices.min {
                abs(candles[$0].time.timeIntervalSince(trade.date)) < abs(candles[$1].time.timeIntervalSince(trade.date))
            } ?? 0
            return Mark(id: trade.id, index: index, price: trade.price, isBuy: trade.isBuy)
        }
    }

    private func timeLabel(_ index: Int, long: Bool = false) -> String {
        guard candles.indices.contains(index) else { return "" }
        let date = candles[index].time
        let bg = Locale(identifier: "bg_BG")
        switch period {
        case .day: return date.formatted(.dateTime.hour().minute().locale(bg))
        case .week: return long ? date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(bg))
                                : date.formatted(.dateTime.weekday(.abbreviated).locale(bg))
        case .month, .quarter: return date.formatted(.dateTime.day().month(.abbreviated).locale(bg))
        case .year, .all: return date.formatted(.dateTime.month(.abbreviated).year(.twoDigits).locale(bg))
        }
    }

    private var xTicks: [Int] {
        guard candles.count > 4 else { return Array(candles.indices) }
        let step = Double(candles.count - 1) / 4
        return (0...4).map { Int((Double($0) * step).rounded()) }
    }

    var body: some View {
        if candles.count < 2 {
            Text("Още няма достатъчно данни")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .frame(maxWidth: .infinity, minHeight: 220)
        } else {
            VStack(spacing: 4) {
                priceChart.frame(height: 230)
                if hasVolume { volumeChart.frame(height: 42) }
            }
        }
    }

    private var priceChart: some View {
        Chart {
            if let reference {
                RuleMark(y: .value("Референция", reference))
                    .lineStyle(StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                    .foregroundStyle(NoirColor.textSecondary)
                    .annotation(position: .top, alignment: .leading, spacing: 2) {
                        Text("\(referenceTitle) \(MoneyFormat.amount(reference))")
                            .font(.system(size: 9))
                            .foregroundStyle(NoirColor.textSecondary)
                    }
            }
            if showsCandles {
                ForEach(Array(candles.enumerated()), id: \.offset) { index, c in
                    RuleMark(x: .value("Време", Double(index)),
                             yStart: .value("Мин.", c.low), yEnd: .value("Макс.", c.high))
                        .lineStyle(StrokeStyle(lineWidth: 1))
                        .foregroundStyle(color(c))
                    RectangleMark(xStart: .value("Време", Double(index) - 0.31),
                                  xEnd: .value("Време", Double(index) + 0.31),
                                  yStart: .value("Отваряне", c.open),
                                  yEnd: .value("Затваряне", c.open == c.close ? c.close + (upper - lower) * 0.003 : c.close))
                        .foregroundStyle(color(c))
                }
            } else {
                ForEach(Array(candles.enumerated()), id: \.offset) { index, c in
                    AreaMark(x: .value("Време", Double(index)),
                             yStart: .value("Долу", lower), yEnd: .value("Цена", c.close))
                        .interpolationMethod(.linear)
                        .foregroundStyle(LinearGradient(colors: [trendColor.opacity(0.28), trendColor.opacity(0)],
                                                        startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Време", Double(index)), y: .value("Цена", c.close))
                        .interpolationMethod(.linear)
                        .lineStyle(StrokeStyle(lineWidth: 1.6, lineJoin: .round))
                        .foregroundStyle(trendColor)
                }
            }
            ForEach(marks) { mark in
                PointMark(x: .value("Време", Double(mark.index)), y: .value("Цена", mark.price))
                    .symbolSize(0)
                    .annotation(position: .overlay) {
                        Text(mark.isBuy ? "К" : "П")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color(white: 0.08))
                            .frame(width: 17, height: 17)
                            .background(Circle().fill(.white))
                            .shadow(color: .black.opacity(0.5), radius: 2)
                    }
            }
            if let selected, candles.indices.contains(selected) {
                RuleMark(x: .value("Избрано", Double(selected)))
                    .lineStyle(StrokeStyle(lineWidth: 0.8))
                    .foregroundStyle(NoirColor.textPrimary.opacity(0.55))
                    .annotation(position: .top, spacing: 4,
                                overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        tooltip(candles[selected], index: selected)
                    }
                PointMark(x: .value("Избрано", Double(selected)), y: .value("Цена", candles[selected].close))
                    .symbolSize(40)
                    .foregroundStyle(NoirColor.textPrimary)
            }
        }
        .chartXScale(domain: -0.6...(Double(candles.count) - 0.4))
        .chartYScale(domain: lower...upper)
        .chartXSelection(value: $selectedX)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(NoirColor.divider)
                AxisValueLabel {
                    if let v = value.as(Double.self) {
                        Text(v.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "bg_BG"))))
                            .font(.system(size: 9))
                            .foregroundStyle(NoirColor.textSecondary)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks(values: xTicks.map(Double.init)) { value in
                AxisValueLabel {
                    if let i = value.as(Double.self) {
                        Text(timeLabel(Int(i)))
                            .font(.system(size: 9))
                            .foregroundStyle(NoirColor.textSecondary)
                    }
                }
            }
        }
        .sensoryFeedback(.selection, trigger: selected)
        .accessibilityLabel("Графика за \(period.rawValue)")
    }

    private func tooltip(_ c: Candle, index: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(MoneyFormat.amount(c.close)) · \(timeLabel(index, long: true))")
                .font(.system(size: 11, weight: .semibold))
            if showsCandles {
                Text("О \(short(c.open))  М \(short(c.high))  Н \(short(c.low))")
                    .font(.system(size: 9.5))
                    .foregroundStyle(NoirColor.textSecondary)
            }
        }
        .monospacedDigit()
        .foregroundStyle(NoirColor.textPrimary)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }

    private func short(_ v: Double) -> String {
        v.formatted(.number.precision(.fractionLength(2)).locale(Locale(identifier: "bg_BG")))
    }

    private var volumeChart: some View {
        let top = candles.map(\.volume).max() ?? 1
        return Chart {
            ForEach(Array(candles.enumerated()), id: \.offset) { index, c in
                RectangleMark(xStart: .value("Време", Double(index) - 0.31),
                              xEnd: .value("Време", Double(index) + 0.31),
                              yStart: .value("Обем", 0), yEnd: .value("Обем", c.volume))
                    .foregroundStyle(color(c).opacity(selected == index ? 0.9 : 0.4))
            }
        }
        .chartXScale(domain: -0.6...(Double(candles.count) - 0.4))
        .chartYScale(domain: 0...max(top, 1))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .accessibilityHidden(true)
    }
}
