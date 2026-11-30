import SwiftUI

/// A slowly moving ribbon of fine white lines behind the content (2026-11-30, from the
/// user's reference "flowing lines" cover). The ribbon follows a meandering spine from the
/// bottom-left to the top-right; its width swings through zero along the way, which makes
/// the twists. The twists slowly travel along the ribbon. Respects Reduce Motion.
struct SilkBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Spine of the ribbon in unit coordinates (x, y), bottom-left to top-right.
    private static let spine: [CGPoint] = [
        CGPoint(x: 0.10, y: 1.08), CGPoint(x: 0.22, y: 0.88), CGPoint(x: 0.04, y: 0.70),
        CGPoint(x: 0.20, y: 0.56), CGPoint(x: 0.42, y: 0.46), CGPoint(x: 0.50, y: 0.30),
        CGPoint(x: 0.70, y: 0.18), CGPoint(x: 1.10, y: 0.08)
    ]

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
        let lineCount = 46
        let samples = 120
        let phase = 0.6 + time * 0.18          // twists drift slowly along the ribbon
        let ink: Color = scheme == .dark ? .white : .black

        // Precompute the spine points and their normals once per frame.
        var centers: [CGPoint] = []
        var normals: [CGVector] = []
        var widths: [CGFloat] = []
        for k in 0...samples {
            let s = Double(k) / Double(samples)
            let a = Self.point(s), b = Self.point(min(s + 0.002, 1))
            var nx = -(b.y - a.y) * size.height
            var ny = (b.x - a.x) * size.width
            let length = max((nx * nx + ny * ny).squareRoot(), 0.0001)
            nx /= length; ny /= length
            let swing = cos(2 * .pi * 1.7 * s + phase) * (0.6 + 0.4 * sin(.pi * s))
            centers.append(CGPoint(x: a.x * size.width, y: a.y * size.height))
            normals.append(CGVector(dx: nx, dy: ny))
            widths.append(size.width * 0.40 * CGFloat(swing))
        }

        for line in 0..<lineCount {
            let u = CGFloat(line) / CGFloat(lineCount - 1) - 0.5
            var path = Path()
            for k in 0...samples {
                let offset = widths[k] * u
                let point = CGPoint(x: centers[k].x + normals[k].dx * offset,
                                    y: centers[k].y + normals[k].dy * offset)
                if k == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            let middle = Double(1 - abs(u) * 1.6)
            let opacity = scheme == .dark ? 0.10 + 0.24 * middle : 0.05 + 0.10 * middle
            context.stroke(path, with: .color(ink.opacity(opacity)), lineWidth: 0.5)
        }
    }

    /// Smooth point on the spine (Catmull-Rom through the spine points), s in 0...1.
    private static func point(_ s: Double) -> CGPoint {
        let n = spine.count - 1
        let f = min(s * Double(n), Double(n) - 0.0001)
        let i = Int(f)
        let t = CGFloat(f - Double(i))
        let p0 = spine[max(i - 1, 0)], p1 = spine[i], p2 = spine[i + 1], p3 = spine[min(i + 2, n)]
        func cr(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
            0.5 * ((2 * b) + (-a + c) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (-a + 3 * b - 3 * c + d) * t * t * t)
        }
        return CGPoint(x: cr(p0.x, p1.x, p2.x, p3.x), y: cr(p0.y, p1.y, p2.y, p3.y))
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        SilkBackground().ignoresSafeArea()
    }
}
