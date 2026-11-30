import SwiftUI

/// Fine white lines woven into two ribbons on a near-black background (2026-11-30).
/// Exact port of the approved CoreGraphics prototype (weave2). Each ribbon is a set of lines
/// blended between two Catmull-Rom edge curves. The edge points wobble very slowly so the silk
/// breathes. Reduce Motion makes it static.
struct SilkBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private typealias P = (x: Double, y: Double)

    private static let edgeA: [P] = [(0.16, 1.04), (0.26, 0.90), (0.04, 0.80), (0.02, 0.70), (0.10, 0.62), (0.30, 0.52),
                                     (0.46, 0.345), (0.50, 0.24), (0.60, 0.11), (0.85, 0.03), (1.15, 0.05)]
    private static let edgeB: [P] = [(0.13, 1.04), (0.02, 0.94), (0.30, 0.84), (0.55, 0.70), (0.52, 0.56), (0.40, 0.45),
                                     (0.48, 0.34), (0.66, 0.35), (0.86, 0.31), (1.00, 0.22), (1.15, 0.17)]
    private static let edgeA2: [P] = edgeA.map { (x: $0.x + 0.03, y: $0.y - 0.025) }
    private static let edgeB2: [P] = edgeB.enumerated().map { i, p in
        (x: p.x - 0.06 * sin(Double(i)), y: p.y + 0.03 * cos(Double(i)))
    }

    private static let samples = 240

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { timeline in
            let time = reduceMotion ? 0 : timeline.date.timeIntervalSinceReferenceDate
            Canvas { context, size in
                draw(in: &context, size: size, time: time)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, time: Double) {
        let W = Double(size.width), H = Double(size.height)
        let dark = scheme == .dark
        let rect = CGRect(origin: .zero, size: size)

        if dark {
            // Prototype gradient (CG y-up 0.3H -> 0.7H) in screen coordinates.
            context.fill(Path(rect), with: .linearGradient(
                Gradient(colors: [Color(white: 0.075), Color(white: 0)]),
                startPoint: CGPoint(x: 0, y: H * 0.7),
                endPoint: CGPoint(x: W, y: H * 0.3)))
        } else {
            context.fill(Path(rect), with: .color(NoirColor.background))
        }

        let inkAlpha = dark ? 1.0 : 0.35
        let ink: Color = dark ? .white : .black

        let a2 = Self.samplesOf(Self.wobble(Self.edgeA2, time: time, seed: 0))
        let b2 = Self.samplesOf(Self.wobble(Self.edgeB2, time: time, seed: 1))
        let a = Self.samplesOf(Self.wobble(Self.edgeA, time: time, seed: 2))
        let b = Self.samplesOf(Self.wobble(Self.edgeB, time: time, seed: 3))

        ribbon(&context, a2, b2, lines: 40, strength: 0.45 * inkAlpha, ink: ink, W: W, H: H)
        ribbon(&context, a, b, lines: 60, strength: 1.0 * inkAlpha, ink: ink, W: W, H: H)
    }

    private func ribbon(_ context: inout GraphicsContext, _ a: [P], _ b: [P], lines: Int,
                        strength: Double, ink: Color, W: Double, H: Double) {
        for l in 0..<lines {
            let u = Double(l) / Double(lines - 1)
            var path = Path()
            for k in 0...Self.samples {
                let x = (a[k].x + (b[k].x - a[k].x) * u) * W
                let y = (a[k].y + (b[k].y - a[k].y) * u) * H
                if k == 0 { path.move(to: CGPoint(x: x, y: y)) } else { path.addLine(to: CGPoint(x: x, y: y)) }
            }
            let alpha = strength * (0.10 + 0.42 * pow(1 - u, 1.3))
            context.stroke(path, with: .color(ink.opacity(alpha)), lineWidth: 0.45)
        }
    }

    /// Tiny slow wobble (+-0.012, period 20-30 s, own phase per point and axis).
    private static func wobble(_ pts: [P], time: Double, seed: Int) -> [P] {
        pts.enumerated().map { i, p in
            let n = Double(i + seed * 11)
            let wx = 2 * Double.pi * time / (20 + 10 * abs(sin(n * 1.7))) + n * 2.3
            let wy = 2 * Double.pi * time / (20 + 10 * abs(cos(n * 1.3))) + n * 3.1 + 1
            return (x: p.x + 0.012 * sin(wx), y: p.y + 0.012 * sin(wy))
        }
    }

    private static func samplesOf(_ pts: [P]) -> [P] {
        (0...samples).map { catmullRom(pts, Double($0) / Double(samples)) }
    }

    private static func catmullRom(_ p: [P], _ s: Double) -> P {
        let n = p.count - 1
        let f = min(s * Double(n), Double(n) - 0.0001)
        let i = Int(f)
        let t = f - Double(i)
        let p0 = p[max(i - 1, 0)], p1 = p[i], p2 = p[i + 1], p3 = p[min(i + 2, n)]
        func c(_ a: Double, _ b: Double, _ c2: Double, _ d: Double) -> Double {
            0.5 * ((2 * b) + (-a + c2) * t + (2 * a - 5 * b + 4 * c2 - d) * t * t + (-a + 3 * b - 3 * c2 + d) * t * t * t)
        }
        return (x: c(p0.x, p1.x, p2.x, p3.x), y: c(p0.y, p1.y, p2.y, p3.y))
    }
}

#Preview {
    SilkBackground().ignoresSafeArea()
}
