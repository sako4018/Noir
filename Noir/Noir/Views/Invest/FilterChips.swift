import SwiftUI

/// Row of capsule chips. Selected = accent background, white text.
struct FilterChips<Option: Hashable>: View {
    let options: [Option]
    let title: (Option) -> String
    @Binding var selection: Option
    var small = false
    var accessibilityPrefix = "Филтър"

    var body: some View {
        HStack(spacing: 8) {
            ForEach(options, id: \.self) { option in
                let selected = option == selection
                Button {
                    selection = option
                } label: {
                    Text(title(option))
                        .font(small ? NoirFont.label : NoirFont.secondary)
                        .foregroundStyle(selected ? Color.white : NoirColor.textPrimary)
                        .padding(.horizontal, small ? 12 : 16)
                        .padding(.vertical, small ? 6 : 8)
                        .background(Capsule().fill(selected ? NoirColor.accent : NoirColor.tile))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(accessibilityPrefix): \(title(option))")
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
            Spacer(minLength: 0)
        }
    }
}
