import SwiftUI

/// Movements in a drawer at the bottom of Home (approved 2026-11-30, option 1):
/// only its top shows; drag it up to see everything.
struct TransactionDrawer: View {
    let transactions: [Transaction]
    /// Height that peeks out when closed (above the tab bar).
    var closedHeight: CGFloat = 250

    @State private var isOpen = false
    @GestureState private var dragY: CGFloat = 0

    var body: some View {
        GeometryReader { geo in
            let openHeight = geo.size.height - 40
            let height = isOpen ? openHeight : closedHeight
            let visible = max(closedHeight - 40, min(openHeight + 20, height - dragY))

            VStack(spacing: 0) {
                VStack(spacing: 10) {
                    Capsule()
                        .fill(NoirColor.textSecondary.opacity(0.5))
                        .frame(width: 36, height: 4)
                    HStack {
                        Text("ДВИЖЕНИЯ")
                        Spacer()
                        Text(isOpen ? "↓ СВИЙ" : "↑ ИЗДЪРПАЙ")
                    }
                    .font(NoirFont.label)
                    .tracking(2)
                    .foregroundStyle(NoirColor.textSecondary)
                }
                .padding(.top, 10)
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.bottom, 4)
                .contentShape(Rectangle())
                .onTapGesture { withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { isOpen.toggle() } }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.isButton)
                .accessibilityLabel(isOpen ? "Свий движенията" : "Покажи всички движения")

                if transactions.isEmpty {
                    Text("Още няма движения")
                        .font(NoirFont.secondary)
                        .foregroundStyle(NoirColor.textSecondary)
                        .padding(.top, 24)
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(isOpen ? transactions : Array(transactions.prefix(3))) { transaction in
                                NavigationLink {
                                    TransactionDetailView(transaction: transaction)
                                } label: {
                                    MonogramRow(transaction: transaction)
                                }
                                .buttonStyle(.plain)
                                Divider().overlay(NoirColor.divider)
                            }
                        }
                        .padding(.horizontal, NoirLayout.screenMargin)
                        .padding(.bottom, 110)   // floating tab bar
                    }
                    .scrollDisabled(!isOpen)
                }
            }
            .frame(width: geo.size.width, height: visible, alignment: .top)
            .background(NoirColor.surface, in: UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28))
            .overlay(alignment: .top) {
                UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28)
                    .stroke(NoirColor.divider, lineWidth: 1)
                    .frame(height: 40)
                    .mask(alignment: .top) { Rectangle().frame(height: 2) }
            }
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

/// A movement without colorful icons: a metal circle with the first letter.
struct MonogramRow: View {
    let transaction: Transaction
    @AppStorage("hideBalances") private var hideBalances = false

    var body: some View {
        HStack(spacing: 12) {
            Text(String(transaction.title.prefix(1)).uppercased())
                .font(.custom("Marcellus", size: 15))
                .foregroundStyle(Color(red: 0.13, green: 0.13, blue: 0.14))
                .frame(width: 36, height: 36)
                .background(
                    LinearGradient(colors: [Color(white: 0.86), Color(white: 0.62)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.title)
                    .font(NoirFont.body)
                    .foregroundStyle(NoirColor.textPrimary)
                    .lineLimit(1)
                Text(transaction.date.formatted(.relative(presentation: .named)
                    .locale(Locale(identifier: "bg_BG"))))
                    .font(NoirFont.label)
                    .foregroundStyle(NoirColor.textSecondary)
            }
            Spacer()
            Text(MoneyFormat.privacy(transaction.amount > 0
                 ? MoneyFormat.signed(transaction.amount, currency: transaction.currency)
                 : MoneyFormat.amount(transaction.amount, currency: transaction.currency), hidden: hideBalances))
                .font(NoirFont.body.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(transaction.amount > 0 && !hideBalances ? NoirColor.income : NoirColor.textPrimary)
        }
        .padding(.vertical, 11)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
