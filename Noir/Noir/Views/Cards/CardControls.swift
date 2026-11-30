import SwiftUI

/// Under the card stack: monthly limit number with a thin line, then text actions.
struct CardControls: View {
    @Bindable var card: Card
    let save: () -> Void
    let showDetails: () -> Void
    let showLimit: () -> Void
    let addCard: () -> Void
    @AppStorage("hideBalances") private var hideBalances = false

    private var progress: Double {
        guard card.monthlyLimit > 0 else { return 0 }
        return min(card.spentThisMonth / card.monthlyLimit, 1)
    }

    private var isOver: Bool { card.spentThisMonth > card.monthlyLimit }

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
                            .fill(isOver ? NoirColor.loss : NoirColor.accent)
                            .frame(width: geo.size.width * (hideBalances ? 0 : progress))
                    }
                }
                .padding(.horizontal, 40)
                .padding(.top, 10)

            HStack(spacing: 18) {
                UnderlineAction(title: card.isFrozen ? "Размрази" : "Замрази") {
                    card.isFrozen.toggle()
                    save()
                }
                UnderlineAction(title: "Детайли", action: showDetails)
                UnderlineAction(title: "Лимит", action: showLimit)
                UnderlineAction(title: "+ Нова карта", isPrimary: true, action: addCard)
            }
            .padding(.top, 10)
            .sensoryFeedback(.selection, trigger: card.isFrozen)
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
