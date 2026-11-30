import SwiftUI

/// Tiny line of recent prices, no axes. Green if up, red if down.
struct Sparkline: View {
    let values: [Double]

    private var recent: [Double] { Array(values.suffix(40)) }
    private var color: Color {
        guard let first = recent.first, let last = recent.last else { return NoirColor.textSecondary }
        return last >= first ? NoirColor.income : NoirColor.loss
    }

    var body: some View {
        Canvas { context, size in
            let v = recent
            guard v.count > 1, let low = v.min(), let high = v.max() else { return }
            let range = max(high - low, 0.0001)
            var path = Path()
            for (i, value) in v.enumerated() {
                let x = size.width * CGFloat(i) / CGFloat(v.count - 1)
                let y = size.height * (1 - CGFloat((value - low) / range))
                if i == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            context.stroke(path, with: .color(color),
                           style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
        .frame(width: 64, height: 28)
        .accessibilityHidden(true)
    }
}
