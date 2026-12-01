import SwiftUI
import SwiftData

/// First launch: the user types how much money they have and how much goes to stocks.
struct OnboardingView: View {
    @Environment(\.modelContext) private var context

    @State private var mainText = ""
    @State private var investText = "10000"
    @State private var includeSamples = true
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            NoirColor.background.ignoresSafeArea()
            BackgroundLines().ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        NoirWordmark(height: 18, color: NoirColor.textPrimary)
                        Text("BANKING BEYOND")
                            .font(.custom("Michroma", size: 11))
                            .tracking(3.5)
                            .foregroundStyle(NoirColor.textPrimary.opacity(0.92))
                            .padding(.bottom, 8)
                        Text("Добре дошъл")
                            .font(NoirFont.screenTitle)
                            .foregroundStyle(NoirColor.textPrimary)
                        Text("Всичко в Noir е симулирано. Въведи колкото искаш — няма истински пари.")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textSecondary)
                    }

                    AmountField(label: "Колко пари имаш в сметката?", text: $mainText)
                    AmountField(label: "Колко искаш да вложиш в акции? (виртуално)", text: $investText)

                    Toggle(isOn: $includeSamples) {
                        Text("Добави примерни движения")
                            .font(NoirFont.body)
                            .foregroundStyle(NoirColor.textPrimary)
                    }
                    .tint(NoirColor.accent)

                    if let errorMessage {
                        Text(errorMessage)
                            .font(NoirFont.secondary)
                            .foregroundStyle(NoirColor.loss)
                    }

                    PrimaryButton(title: "Започни", action: start)
                }
                .padding(.horizontal, NoirLayout.screenMargin)
                .padding(.top, 60)
            }
        }
    }

    private func start() {
        guard let main = MoneyFormat.parse(mainText), main >= 0 else {
            errorMessage = "Въведи сума за сметката, например 2500."
            return
        }
        guard let invest = MoneyFormat.parse(investText), invest >= 0 else {
            errorMessage = "Въведи сума за акциите, например 10000."
            return
        }
        SampleData.setUp(mainBalance: main, investingCash: invest,
                         includeSampleHistory: includeSamples, context: context)
    }
}

#Preview {
    OnboardingView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
