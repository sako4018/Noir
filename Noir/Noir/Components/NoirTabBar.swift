import SwiftUI

/// Tab bar variant A (approved 2026-11-30): five thin icons in a small floating capsule,
/// no labels; the active one is bright with a small metal dot under it.
struct NoirTabBar: View {
    @Binding var selection: Int

    private let items: [(icon: String, title: String)] = [
        ("house", "Начало"),
        ("creditcard", "Карти"),
        ("chart.line.uptrend.xyaxis", "Акции"),
        ("clock", "История"),
        ("person", "Профил")
    ]

    var body: some View {
        HStack(spacing: 0) {
            ForEach(items.indices, id: \.self) { index in
                let isActive = selection == index
                Button {
                    selection = index
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: items[index].icon)
                            .font(.system(size: 19, weight: .light))
                            .foregroundStyle(isActive ? NoirColor.textPrimary : NoirColor.textSecondary)
                        Circle()
                            .fill(LinearGradient(colors: [Color(white: 0.92), Color(white: 0.6)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 4, height: 4)
                            .opacity(isActive ? 1 : 0)
                    }
                    .frame(width: 52, height: 52)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(items[index].title)
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 3)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(.white.opacity(0.08), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
        .sensoryFeedback(.selection, trigger: selection)
        .animation(.snappy(duration: 0.2), value: selection)
    }
}
