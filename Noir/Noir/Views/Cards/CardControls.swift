import SwiftUI

/// Under the card stack: monthly limit number with a thin line, then text actions.
struct CardControls: View {
    @Bindable var card: Card
    let save: () -> Void
    let showDetails: () -> Void
    let showLimit: () -> Void
    let addCard: () -> Void
    let pay: () -> Void
    @AppStorage("hideBalances") private var hideBalances = false

    private var progress: Double {
        guard card.monthlyLimit > 0 else { return 0 }
        return min(card.spentThisMonth / card.monthlyLimit, 1)
    }

    private var isOver: Bool { card.spentThisMonth > card.monthlyLimit }

    private func circle(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 6) {
            Button(action: action) {
                Image(systemName: symbol).font(.system(size: 17, weight: .regular))
            }
            .buttonStyle(RevealCircleStyle(title: title, showsBubble: false))
            .accessibilityLabel(title)
            Text(title)
                .font(NoirFont.label)
                .foregroundStyle(NoirColor.textSecondary)
                .fixedSize()
                .accessibilityHidden(true)
        }
    }

    private func plain(_ value: Double) -> String {
        MoneyFormat.amount(value).replacingOccurrences(of: " €", with: "").replacingOccurrences(of: "\u{00A0}€", with: "")
    }

    var body: some View {
        VStack(spacing: 0) {
            CapsCaption(text: "МЕСЕЧЕН ЛИМИТ")
            (Text(hideBalances ? "••••" : plain(card.spentThisMonth))
                .font(.custom(NoirFont.family, size: 34, relativeTo: .title).weight(.light))
                .foregroundStyle(NoirColor.textPrimary)
             + Text(hideBalances ? " / •••• €" : " / \(plain(card.monthlyLimit)) €")
                .font(.custom(NoirFont.family, size: 18, relativeTo: .body).weight(.light))
                .foregroundStyle(NoirColor.textSecondary))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.top, 2)
                .accessibilityLabel("Похарчено \(MoneyFormat.privacy(MoneyFormat.amount(card.spentThisMonth), hidden: hideBalances)) от \(MoneyFormat.privacy(MoneyFormat.amount(card.monthlyLimit), hidden: hideBalances))")

            Rectangle()
                .fill(NoirColor.textSecondary.opacity(0.25))
                .frame(height: 2)
                .overlay(alignment: .leading) {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(isOver ? NoirColor.loss : NoirColor.textPrimary.opacity(0.85))
                            .frame(width: geo.size.width * (hideBalances ? 0 : progress))
                    }
                }
                .padding(.horizontal, 40)
                .padding(.top, 10)

            // Variant 1 (approved 2026-11-30): like Home — small circles with names, big metal "Плати".
            HStack(alignment: .top, spacing: 12) {
                circle(card.isFrozen ? "Размрази" : "Замрази",
                       symbol: card.isFrozen ? "sun.max" : "snowflake") {
                    card.isFrozen.toggle()
                    save()
                }
                circle("Детайли", symbol: "eye", action: showDetails)
                Button(action: pay) {
                    HStack(spacing: 8) {
                        Image(systemName: "wave.3.right")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Плати")
                            .font(NoirFont.body.weight(.bold))
                    }
                    .foregroundStyle(Color(red: 0.11, green: 0.11, blue: 0.13))
                    .padding(.horizontal, 24)
                    .frame(height: 50)
                    .background(
                        LinearGradient(stops: [
                            .init(color: Color(white: 0.92), location: 0),
                            .init(color: Color(white: 0.78), location: 0.55),
                            .init(color: Color(white: 0.64), location: 1)
                        ], startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: Capsule())
                    .overlay(Capsule().strokeBorder(.white.opacity(0.5), lineWidth: 0.5))
                    .shadow(color: .black.opacity(0.35), radius: 10, y: 5)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Плати безконтактно")
                circle("Лимит", symbol: "gauge.with.needle", action: showLimit)
            }
            .padding(.top, 16)
            .sensoryFeedback(.selection, trigger: card.isFrozen)

            Button("+ Нова карта", action: addCard)
                .font(NoirFont.secondary)
                .foregroundStyle(NoirColor.textSecondary)
                .frame(minHeight: 36)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Small sheet with the slider for the monthly limit.
struct CardLimitSheet: View {
    @Bindable var card: Card
    let save: () -> Void
    @AppStorage("hideBalances") private var hideBalances = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SheetHeader(title: "Месечен лимит", subtitle: card.name)
            Text(MoneyFormat.privacy(MoneyFormat.amount(card.monthlyLimit), hidden: hideBalances))
                .font(.custom(NoirFont.family, size: 34, relativeTo: .title).weight(.light))
                .monospacedDigit()
                .foregroundStyle(NoirColor.textPrimary)
            Slider(value: $card.monthlyLimit, in: 100...10000, step: 50) { editing in
                if !editing { save() }
            }
            .tint(NoirColor.accent)
            .accessibilityLabel("Месечен лимит")
            Spacer()
        }
        .padding(NoirLayout.screenMargin)
    }
}
