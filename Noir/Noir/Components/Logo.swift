import SwiftUI

/// The Noir mark: a slanted N woven from one ribbon, with a soft shade in the fold
/// (approved 2026-11-30). Drawn in code so it stays sharp at any size and works on any background.
struct NoirMark: View {
    var color: Color = .white
    var shade: Color = Color(white: 0.48)

    /// Width / height of the mark's bounding box.
    static let aspect: CGFloat = 820.0 / 436.0

    var body: some View {
        Canvas { context, size in
            // Designed on a 1024 grid; the mark lives in x 100...920, y 294...730.
            let scale = size.width / 820
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
                CGPoint(x: (x - 100) * scale, y: (y - 294) * scale)
            }
            func segment(_ a: CGPoint, _ b: CGPoint) -> Path {
                var path = Path()
                path.move(to: a)
                path.addLine(to: b)
                return path
            }
            let left = segment(p(150, 680), p(410, 344))
            let middleStart = p(410, 344), middleEnd = p(600, 680)
            let middle = segment(middleStart, middleEnd)
            let right = segment(p(600, 680), p(870, 344))
            let line = StrokeStyle(lineWidth: 100 * scale, lineCap: .round)
            let gap = StrokeStyle(lineWidth: 142 * scale, lineCap: .round)

            context.drawLayer { layer in
                layer.stroke(right, with: .color(color), style: line)

                var eraser = layer
                eraser.blendMode = .destinationOut
                eraser.stroke(middle, with: .color(.black), style: gap)
                let fold = Gradient(stops: [.init(color: shade, location: 0), .init(color: color, location: 0.4)])
                layer.stroke(middle, with: .linearGradient(fold, startPoint: middleStart, endPoint: middleEnd),
                             style: line)

                eraser.stroke(left, with: .color(.black), style: gap)
                layer.stroke(left, with: .color(color), style: line)
            }
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// Mark + "NOIR" with wide tracking, as approved.
struct NoirWordmark: View {
    var height: CGFloat = 20
    var color: Color = .white

    var body: some View {
        HStack(spacing: height * 0.7) {
            NoirMark(color: color, shade: color.opacity(0.45))
                .frame(height: height * 0.85)
            Text("NOIR")
                .font(.custom(NoirFont.family, size: height).weight(.bold))
                .tracking(height * 0.45)
                .foregroundStyle(color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Noir")
    }
}

#Preview {
    VStack(spacing: 40) {
        NoirMark().frame(width: 200)
        NoirWordmark(height: 28)
        NoirWordmark(height: 28, color: .black).padding().background(.white)
    }
    .padding()
    .background(.black)
}

/// Big N, small grey "NOIR" and the big light "BANKING BEYOND" line in Michroma
/// (approved 2026-12-01, NOIR/BANKING BEYOND swapped the same day).
/// Used on the start screens (lock, create PIN, first launch).
struct NoirBrandBlock: View {
    var markWidth: CGFloat = 200
    var showsTagline = true

    var body: some View {
        VStack(spacing: 0) {
            NoirMark(color: NoirColor.textPrimary, shade: NoirColor.textSecondary)
                .frame(width: markWidth)
            // Small grey NOIR above the big light BANKING BEYOND (swapped 2026-12-01).
            Text("NOIR")
                .font(.custom(NoirFont.family, size: markWidth * 0.06).weight(.bold))
                .tracking(markWidth * 0.04)
                .foregroundStyle(NoirColor.textSecondary)
                .padding(.top, markWidth * 0.1)
            if showsTagline {
                Text("BANKING BEYOND")
                    .font(.custom("Michroma", size: max(14, markWidth * 0.1)))
                    .tracking(markWidth * 0.01)
                    .foregroundStyle(NoirColor.textPrimary)
                    .shadow(color: NoirColor.textPrimary.opacity(0.35), radius: 6)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, markWidth * 0.05)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Noir, banking beyond")
    }
}
