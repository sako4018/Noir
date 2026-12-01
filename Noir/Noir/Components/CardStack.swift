import SwiftUI
import CoreMotion

/// Reads the phone's tilt so the cards can move like real objects (direction C, approved 2026-11-30).
@Observable
final class MotionTilt {
    private(set) var roll: Double = 0    // left / right, radians
    private(set) var pitch: Double = 0   // forward / back, radians
    private let manager = CMMotionManager()
    private var users = 0

    func start() {
        users += 1
        guard users == 1, manager.isDeviceMotionAvailable else { return }
        manager.deviceMotionUpdateInterval = 1.0 / 30
        manager.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let self, let attitude = motion?.attitude else { return }
            // Phones are usually held at ~45°, so tilt is measured from there and kept small.
            self.roll = max(-0.5, min(0.5, attitude.roll))
            self.pitch = max(-0.5, min(0.5, attitude.pitch - 0.8))
        }
    }

    func stop() {
        users = max(0, users - 1)
        if users == 0 { manager.stopDeviceMotionUpdates() }
    }
}

/// A pile of up to three cards, tilted in 3D. Tap the front card to bring the next one forward.
/// Dragging also tilts the pile, so it feels alive in the simulator (which has no motion sensor).
struct CardStack: View {
    let cards: [Card]
    let holder: String
    /// Optional: index (in `cards`) of the card that is currently in front.
    var selection: Binding<Int>? = nil
    /// false = lying "on the table" (Home); true = standing up straight (Cards tab, 2026-11-30).
    var upright: Bool = false
    /// If set, a tap calls this instead of bringing the next card forward (Home opens the Cards tab).
    var onTap: (() -> Void)? = nil

    @State private var front = 0
    @State private var drag: CGSize = .zero
    @State private var motion = MotionTilt()

    private var ordered: [Card] {
        guard !cards.isEmpty else { return [] }
        let start = front % cards.count
        // Cards tab (upright): the chosen card fully visible, the next one peeking out behind it
        // as a slight fan (variant D, approved 2026-11-30); tap swaps them.
        return Array((cards[start...] + cards[..<start]).prefix(upright ? 2 : 3))
    }

    private var frontShine: CGPoint {
        let x = motion.roll + Double(drag.width) / 150
        let y = motion.pitch + Double(drag.height) / 150
        return CGPoint(x: max(-1, min(1, x)), y: max(-1, min(1, y)))
    }

    private func layer(_ card: Card, depth: Int) -> some View {
        // Home: "cards on the table", a bit more upright (2026-11-30). Cards tab: straight, back cards barely fanned.
        let angles: [Double] = upright ? [0, 5, 8] : [-7, -3, 0]
        let face = PlatinumCard(number: CardNumber.full(for: card),
                                holder: holder,
                                expiry: card.expiry,
                                tier: card.isVirtual ? "VIRTUAL" : "PLATINUM",
                                isFrozen: card.isFrozen,
                                shine: depth == 0 ? frontShine : CGPoint(x: 0.2, y: 0.1),
                                isGraphite: card.isVirtual)
        return face
            .scaleEffect(upright ? 1 : 1 - CGFloat(depth) * 0.06)
            .offset(x: CGFloat(depth) * (upright ? 6 : 22), y: -CGFloat(depth) * (upright ? 10 : 38))
            .rotationEffect(.degrees(angles[depth]))
            .brightness(-Double(depth) * 0.22)
            .zIndex(Double(3 - depth))
            .allowsHitTesting(depth == 0)
            .transition(depth > 0 ? .opacity : upright
                ? .asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity),
                              removal: .move(edge: .leading).combined(with: .opacity))
                : .opacity)
    }

    var body: some View {
        let tiltScale = upright ? 0.5 : 1.0
        let tiltX = (motion.pitch * 20 - Double(drag.height) / 12) * tiltScale
        let tiltY = (motion.roll * 26 + Double(drag.width) / 10) * tiltScale

        ZStack {
            ForEach(Array(ordered.enumerated().reversed()), id: \.element.id) { depth, card in
                layer(card, depth: depth)
            }
        }
        .padding(.horizontal, 6)
        .padding(.top, 40)
        .rotation3DEffect(.degrees((upright ? 0 : 20) + tiltX), axis: (x: 1, y: 0, z: 0), perspective: 0.6)
        .rotation3DEffect(.degrees(tiltY), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
        .animation(.interactiveSpring(response: 0.35, dampingFraction: 0.75), value: drag)
        .contentShape(Rectangle())
        .onTapGesture {
            if let onTap { onTap(); return }
            guard cards.count > 1 else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { front += 1 }
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { drag = CGSize(width: max(-90, min(90, $0.translation.width)),
                                           height: max(-90, min(90, $0.translation.height))) }
                .onEnded { _ in drag = .zero }
        )
        .sensoryFeedback(.selection, trigger: front)
        .onChange(of: selection?.wrappedValue) { _, new in
            if let new, !cards.isEmpty, new != front % cards.count {
                withAnimation(.spring(response: 0.45, dampingFraction: 0.8)) { front = new }
            }
        }
        .onChange(of: front) { _, _ in
            if !cards.isEmpty { selection?.wrappedValue = front % cards.count }
        }
        .onAppear {
            motion.start()
            if let selection { front = selection.wrappedValue }   // keep the shown card in sync
        }
        .onDisappear { motion.stop() }
        .accessibilityElement(children: .contain)
        .accessibilityHint(onTap != nil ? "Докосни, за да отвориш Карти" : cards.count > 1 ? "Докосни, за да видиш следващата карта" : "")
    }
}
