import SwiftUI

/// Temporary screen used until each tab gets its approved design.
struct ScreenPlaceholder: View {
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(NoirFont.screenTitle)
                .foregroundStyle(NoirColor.textPrimary)
            Text("Този екран предстои.")
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
            Spacer()
        }
        .padding(.horizontal, NoirLayout.screenMargin)
        .padding(.top, 28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NoirColor.background)
    }
}

#Preview {
    ScreenPlaceholder(title: "Начало")
}
