import SwiftUI

// Shared pieces of the "Предмет" look (approved 2026-11-30): soft spotlight background,
// text actions with a line under them, metal letter circles, small spaced captions,
// and a pull-up drawer at the bottom of the screen.

/// Silk-lines background behind the content (dark: prototype look, light: plain background + dark lines).
struct NoirSpotlight: View {
    let mood: BackgroundMood
    /// Lifts the black to a soft grey (Cards tab, when the black graphite card is in front, 2026-11-30).
    var lifted: Bool = false
    @Environment(\.colorScheme) private var scheme

    init(_ mood: BackgroundMood = .lively, lifted: Bool = false) {
        self.mood = mood
        self.lifted = lifted
    }

    var body: some View {
        Group {
            if mood == .market {
                // Акции: plain background, no lines (asked 2026-11-30).
                if scheme == .dark {
                    LinearGradient(colors: [Color(white: 0.075), .black],
                                   startPoint: .bottomLeading, endPoint: .topTrailing)
                } else {
                    NoirColor.background
                }
            } else {
                SilkBackground(mood: mood)
            }
        }
        .overlay {
            // Clean, lighter grey without the silk lines (the graphite card already has them).
            ZStack {
                LinearGradient(colors: [Color(white: 0.27), Color(white: 0.17)],
                               startPoint: .top, endPoint: .bottom)
                SilkSpiral()
            }
            .opacity(lifted && scheme == .dark ? 1 : 0)
                .animation(.easeInOut(duration: 0.45), value: lifted)
        }
        .ignoresSafeArea()
    }
}

/// A word with a thin line under it. `isPrimary` = the one blue action of the screen.
struct UnderlineAction: View {
    let title: String
    var isPrimary = false
    var isSelected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(NoirFont.secondary.weight(.semibold))
                .foregroundStyle(isPrimary || isSelected ? NoirColor.accent : NoirColor.textPrimary)
                .padding(.bottom, 4)
                .overlay(alignment: .bottom) {
                    Rectangle()
                        .fill(isPrimary || isSelected ? NoirColor.accent : NoirColor.textSecondary.opacity(0.5))
                        .frame(height: 1)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// Metal circle with one letter, instead of colorful icons.
struct MetalMonogram: View {
    let letter: String
    var size: CGFloat = 36

    var body: some View {
        Text(letter.prefix(1).uppercased())
            .font(.custom("Marcellus", size: size * 0.42))
            .foregroundStyle(Color(red: 0.13, green: 0.13, blue: 0.14))
            .frame(width: size, height: size)
            .background(LinearGradient(colors: [Color(white: 0.86), Color(white: 0.62)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: Circle())
            .accessibilityHidden(true)
    }
}

/// Small spaced capitals, e.g. "ОБЩО САЛДО".
struct CapsCaption: View {
    let text: String
    var body: some View {
        Text(text.uppercased())
            .font(NoirFont.label)
            .tracking(2)
            .foregroundStyle(NoirColor.textSecondary)
    }
}

/// Pull-up drawer pinned to the bottom. Only `closedHeight` shows; drag up or tap the
/// handle to open. `content` gets `isOpen` so it can show more rows when open.
struct NoirDrawer<Header: View, Content: View>: View {
    var closedHeight: CGFloat = 250
    @ViewBuilder var header: () -> Header
    @ViewBuilder var content: (_ isOpen: Bool) -> Content

    @State private var isOpen = false
    @GestureState private var dragY: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let openHeight = geo.size.height - 40
            let height = isOpen ? openHeight : closedHeight
            let visible = max(closedHeight - 40, min(openHeight + 20, height - dragY))

            VStack(alignment: .leading, spacing: 0) {
                Capsule()
                    .fill(NoirColor.textSecondary.opacity(0.5))
                    .frame(width: 36, height: 4)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .contentShape(Rectangle())
                    .onTapGesture { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { isOpen.toggle() } }
                    .accessibilityAddTraits(.isButton)
                    .accessibilityLabel(isOpen ? "Свий" : "Разгъни")
                header()
                ScrollView {
                    content(isOpen)
                        .padding(.bottom, 110)   // floating tab bar
                }
                .scrollDisabled(!isOpen)
            }
            .padding(.horizontal, NoirLayout.screenMargin)
            .frame(width: geo.size.width, height: visible, alignment: .top)
            .background(NoirColor.surface, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
            .frame(maxHeight: .infinity, alignment: .bottom)
            .gesture(
                DragGesture()
                    .updating($dragY) { value, state, _ in state = value.translation.height }
                    .onEnded { value in
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                            if value.predictedEndTranslation.height < -80 { isOpen = true }
                            if value.predictedEndTranslation.height > 80 { isOpen = false }
                        }
                    }
            )
        }
        .ignoresSafeArea(edges: .bottom)
    }
}
