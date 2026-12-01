import SwiftUI

/// The one switcher used everywhere (2026-11-30), style B "Светеща линия":
/// just words on a thin hairline; under the chosen one a short white line glows and slides
/// to the next choice. Replaced the pull-up drawers and all other "pick one" controls.
struct NoirSegment<Value: Hashable>: View {
    let options: [(Value, String)]
    @Binding var selection: Value
    @Namespace private var glow

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.0) { value, title in
                let isOn = selection == value
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) { selection = value }
                } label: {
                    Text(title)
                        .font(NoirFont.secondary.weight(.semibold))
                        .foregroundStyle(isOn ? NoirColor.textPrimary : NoirColor.textSecondary.opacity(0.85))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .overlay(alignment: .bottom) {
                            if isOn {
                                GeometryReader { geo in
                                    Capsule()
                                        .fill(LinearGradient(colors: [.clear, NoirColor.textPrimary,
                                                                      NoirColor.textPrimary, .clear],
                                                             startPoint: .leading, endPoint: .trailing))
                                        .frame(width: geo.size.width * 0.7, height: 2)
                                        .frame(maxWidth: .infinity)
                                        .shadow(color: NoirColor.textPrimary.opacity(0.7), radius: 6)
                                }
                                .frame(height: 2)
                                .matchedGeometryEffect(id: "glow", in: glow)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .background(alignment: .bottom) {
            Rectangle()
                .fill(NoirColor.divider)
                .frame(height: 1)
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}
