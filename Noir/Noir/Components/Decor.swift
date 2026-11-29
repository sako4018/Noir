import SwiftUI

/// Faint wavy lines behind the content (approved 2.6, Postbank-inspired).
struct BackgroundLines: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            let color: Color = scheme == .dark ? .white.opacity(0.07) : NoirColor.accent.opacity(0.08)
            var y: CGFloat = 60
            var seed: CGFloat = 0
            while y < size.height + 40 {
                let wave = 18 + 8 * sin(seed)
                var path = Path()
                path.move(to: CGPoint(x: -20, y: y))
                path.addCurve(to: CGPoint(x: size.width * 0.66, y: y + wave * 0.4),
                              control1: CGPoint(x: size.width * 0.26, y: y - wave),
                              control2: CGPoint(x: size.width * 0.41, y: y + wave * 1.6))
                path.addCurve(to: CGPoint(x: size.width + 20, y: y + wave * 0.8),
                              control1: CGPoint(x: size.width * 0.8, y: y - wave * 0.6),
                              control2: CGPoint(x: size.width * 0.92, y: y - wave))
                context.stroke(path, with: .color(color), lineWidth: 1)
                y += 68
                seed += 1.3
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The "living spiral" chart (approved 2.5): a bundle of glowing lines that follow the data
/// and fan out towards the newest values. `values` are oldest first.
struct SpiralChart: View {
    let values: [Double]
    var lineCount: Int = 18

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { context, size in
            guard values.count > 1, let minV = values.min(), let maxV = values.max() else { return }
            let range = max(maxV - minV, 0.0001)
            let palette: [Color] = scheme == .dark
                ? [Color(red: 0.24, green: 0.48, blue: 1.0), Color(red: 0.36, green: 0.55, blue: 1.0),
                   Color(red: 0.56, green: 0.69, blue: 1.0), .white, Color(red: 0.79, green: 0.84, blue: 0.94)]
                : [Color(red: 0.12, green: 0.36, blue: 0.85), Color(red: 0.24, green: 0.47, blue: 0.9),
                   Color(red: 0.06, green: 0.16, blue: 0.42), Color(red: 0.62, green: 0.71, blue: 0.88)]

            func point(_ index: Int, offset: CGFloat) -> CGPoint {
                let t = CGFloat(index) / CGFloat(values.count - 1)
                let x = t * size.width
                let normalized = CGFloat((values[index] - minV) / range)
                let y = size.height * 0.85 - normalized * size.height * 0.7
                return CGPoint(x: x, y: y + offset * t * t)   // spread grows to the right
            }

            func path(offset: CGFloat) -> Path {
                var path = Path()
                path.move(to: point(0, offset: offset))
                for index in 1..<values.count {
                    let previous = point(index - 1, offset: offset)
                    let current = point(index, offset: offset)
                    let mid = CGPoint(x: (previous.x + current.x) / 2, y: (previous.y + current.y) / 2)
                    path.addQuadCurve(to: mid, control: previous)
                }
                path.addLine(to: point(values.count - 1, offset: offset))
                return path
            }

            // Soft painterly layer.
            var soft = context
            soft.addFilter(.blur(radius: 12))
            for i in 0..<5 {
                let offset = CGFloat(i - 2) * 22
                soft.stroke(path(offset: offset), with: .color(palette[i % palette.count].opacity(0.22)),
                            style: StrokeStyle(lineWidth: 18, lineCap: .round))
            }
            // Thin glowing lines.
            var sharp = context
            sharp.addFilter(.shadow(color: palette[0].opacity(0.6), radius: 3))
            for i in 0..<lineCount {
                let offset = CGFloat(i - lineCount / 2) * 5
                let width = [0.6, 1.2, 1.8, 0.9, 2.4][i % 5]
                let opacity = [0.85, 0.6, 0.75, 0.45, 0.9][i % 5]
                sharp.stroke(path(offset: offset), with: .color(palette[i % palette.count].opacity(opacity)),
                             style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
        }
        .accessibilityHidden(true)
    }
}

/// Title block at the top of a bottom sheet.
struct SheetHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(NoirFont.screenTitle)
                .foregroundStyle(NoirColor.textPrimary)
            if let subtitle {
                Text(subtitle)
                    .font(NoirFont.secondary)
                    .foregroundStyle(NoirColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Labeled money input with the decimal keyboard.
struct AmountField: View {
    let label: String
    @Binding var text: String
    var currencySymbol: String = "€"

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            HStack {
                TextField("0,00", text: $text)
                    .keyboardType(.decimalPad)
                    .font(NoirFont.section)
                    .foregroundStyle(NoirColor.textPrimary)
                    .accessibilityLabel(label)
                Text(currencySymbol)
                    .font(NoirFont.section)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            .padding(.horizontal, 16)
            .frame(height: NoirLayout.buttonHeight)
            .background(NoirColor.tile, in: RoundedRectangle(cornerRadius: NoirLayout.tileRadius))
        }
    }
}

#Preview {
    SpiralChart(values: (0..<60).map { 100 + sin(Double($0) / 6) * 8 + Double($0) * 0.3 })
        .frame(height: 300)
        .background(.black)
}
