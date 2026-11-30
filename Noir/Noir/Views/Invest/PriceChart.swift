import SwiftUI
import Charts

/// Clean price chart (line + soft area), like real stock apps.
struct PriceChart: View {
    let values: [Double]
    var showsAxis = true
    var allowsScrub = true

    @State private var selectedIndex: Int?

    private var points: [(index: Int, value: Double)] {
        values.enumerated().map { (index: $0.offset, value: $0.element) }
    }

    private var domain: ClosedRange<Double> {
        let low = values.min() ?? 0
        let high = values.max() ?? 1
        let pad = max((high - low) * 0.08, 0.01)
        return (low - pad)...(high + pad)
    }

    private var selectedValue: Double? {
        guard let i = selectedIndex, values.indices.contains(i) else { return nil }
        return values[i]
    }

    private static func number(_ value: Double) -> String {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "bg_BG")
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: value)) ?? ""
    }

    var body: some View {
        if values.count < 2 {
            Text("Няма данни")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            VStack(alignment: .leading, spacing: 6) {
                if allowsScrub {
                    Text(selectedValue.map { Self.number($0) } ?? " ")
                        .font(NoirFont.body)
                        .monospacedDigit()
                        .foregroundStyle(NoirColor.textPrimary)
                        .opacity(selectedValue == nil ? 0 : 1)
                }
                chart
            }
        }
    }

    private var chart: some View {
        Chart {
            ForEach(points, id: \.index) { p in
                AreaMark(x: .value("t", p.index),
                         yStart: .value("min", domain.lowerBound),
                         yEnd: .value("Цена", p.value))
                    .interpolationMethod(.catmullRom)
                    .foregroundStyle(LinearGradient(
                        colors: [NoirColor.accent.opacity(0.25), NoirColor.accent.opacity(0)],
                        startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("t", p.index), y: .value("Цена", p.value))
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2))
                    .foregroundStyle(NoirColor.accent)
            }
            if allowsScrub, let i = selectedIndex, let v = selectedValue {
                RuleMark(x: .value("t", i))
                    .lineStyle(StrokeStyle(lineWidth: 1))
                    .foregroundStyle(NoirColor.textSecondary.opacity(0.6))
                PointMark(x: .value("t", i), y: .value("Цена", v))
                    .symbolSize(60)
                    .foregroundStyle(NoirColor.accent)
            }
        }
        .chartYScale(domain: domain)
        .chartXScale(domain: 0...(values.count - 1))
        .chartXAxis(.hidden)
        .chartYAxis {
            if showsAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5)).foregroundStyle(NoirColor.divider)
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(Self.number(v))
                                .font(NoirFont.label)
                                .foregroundStyle(NoirColor.textSecondary)
                        }
                    }
                }
            }
        }
        .modifier(ScrubModifier(enabled: allowsScrub, selection: $selectedIndex))
    }
}

private struct ScrubModifier: ViewModifier {
    let enabled: Bool
    @Binding var selection: Int?

    func body(content: Content) -> some View {
        if enabled {
            content
                .chartXSelection(value: $selection)
                .sensoryFeedback(.selection, trigger: selection)
        } else {
            content
        }
    }
}
