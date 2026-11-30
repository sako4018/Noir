import SwiftUI

/// A slowly moving ribbon of fine lines behind the content (requested 2026-11-30, from the
/// user's two references). The ribbon is many curves between two edge curves that cross,
/// so it looks like twisting silk. `style` picks the look: many thin "mesh" lines or a few
/// glowing ones. Respects Reduce Motion (then it stands still).
struct SilkBackground: View {
    enum Style: String { case mesh, glow }
    var style: Style = .mesh

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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
        let lines = style == .mesh ? 70 : 12
        let dark = scheme == .dark
        let base: Color = style == .mesh
            ? (dark ? Color(red: 0.62, green: 0.78, blue: 0.76) : Color(red: 0.1, green: 0.2, blue: 0.22))
            : (dark ? .white : .black)

        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * size.width, y: y * size.height) }
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
            CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
        }

        let slow = time * 0.25
        // Two edges of the ribbon; every line is a blend between them.
        // mesh: a rising wisp like the first reference; glow: a twist like the second.
        let w1 = 0.05 * sin(slow), w2 = 0.04 * cos(slow * 0.8)
        let a0, a1, a2, a3, b0, b1, b2, b3: CGPoint
        if style == .mesh {
            a0 = p(0.05, 1.10); a1 = p(1.30 + w1, 0.75); a2 = p(-0.50, 0.45 + w2); a3 = p(0.55, -0.10)
            b0 = p(0.45, 1.10); b1 = p(0.70, 0.70 + w2); b2 = p(0.30 + w1, 0.30); b3 = p(1.15, 0.10)
        } else {
            a0 = p(-0.30, 0.70); a1 = p(0.90 + w1, 1.10); a2 = p(0.20, 0.00 + w2); a3 = p(1.10, 0.25)
            b0 = p(-0.10, 1.00); b1 = p(1.30, 0.60 + w2); b2 = p(-0.20 + w1, 0.50); b3 = p(0.80, -0.10)
        }

        func ribbonLine(_ t: CGFloat, wobble: CGFloat) -> Path {
            var path = Path()
            path.move(to: mix(a0, b0, t))
            var c1 = mix(a1, b1, t), c2 = mix(a2, b2, t)
            c1.x += wobble; c2.x -= wobble
            path.addCurve(to: mix(a3, b3, t), control1: c1, control2: c2)
            return path
        }

        if style == .glow {
            var soft = context
            soft.addFilter(.blur(radius: 26))
            soft.stroke(ribbonLine(0.5, wobble: 0), with: .color(base.opacity(dark ? 0.16 : 0.06)),
                        style: StrokeStyle(lineWidth: size.width * 0.22, lineCap: .round))
        }

        for i in 0..<lines {
            let t = CGFloat(i) / CGFloat(lines - 1)
            let wobble = CGFloat(sin(slow * 1.5 + Double(i) * 0.08)) * size.width * 0.01
            // Brighter in the middle of the ribbon, fading to the edges.
            let edgeFade = 1 - abs(t - 0.5) * 1.6
            let opacity: Double = style == .mesh
                ? (dark ? 0.08 + 0.26 * Double(edgeFade) : 0.03 + 0.08 * Double(edgeFade))
                : (dark ? 0.10 + 0.45 * Double(edgeFade) : 0.05 + 0.15 * Double(edgeFade))
            context.stroke(ribbonLine(t, wobble: wobble), with: .color(base.opacity(max(0, opacity))),
                           lineWidth: style == .mesh ? 0.5 : 0.9)
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        SilkBackground(style: .mesh).ignoresSafeArea()
    }
}
