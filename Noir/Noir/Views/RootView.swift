import SwiftUI
import SwiftData

/// Shows onboarding until the user has entered their money, then the 5 tabs (N2: native
/// iOS tab bar, which floats as glass on current iOS).
struct RootView: View {
    @Query private var accounts: [Account]

    var body: some View {
        if accounts.isEmpty {
            OnboardingView()
        } else {
            TabView {
                Tab("Начало", systemImage: "house") {
                    HomeView()
                }
                Tab("Карти", systemImage: "creditcard") {
                    CardsView()
                }
                Tab("Акции", systemImage: "chart.line.uptrend.xyaxis") {
                    InvestView()
                }
                Tab("Анализ", systemImage: "chart.pie") {
                    AnalyticsView()
                }
                Tab("Профил", systemImage: "person.crop.circle") {
                    ProfileView()
                }
            }
            .tint(NoirColor.accent)
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
