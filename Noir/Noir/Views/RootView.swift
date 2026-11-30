import SwiftUI
import SwiftData

/// Shows onboarding until the user has entered their money, then the 5 tabs (N2: native
/// iOS tab bar, which floats as glass on current iOS).
struct RootView: View {
    @Query private var accounts: [Account]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hideBalances") private var hideBalances = false
    /// Once the user has hidden the amounts, they stay protected: leaving the app hides them again.
    @AppStorage("privacyLockOn") private var privacyLockOn = false
    /// Debug/screenshots: launch with `-startTab 2` to open a tab, `-demo YES` to skip onboarding.
    @State private var selectedTab = UserDefaults.standard.integer(forKey: "startTab")

    var body: some View {
        if accounts.isEmpty {
            OnboardingView()
                .onAppear {
                    #if DEBUG
                    if UserDefaults.standard.bool(forKey: "demo") {
                        SampleData.setUp(mainBalance: 2480.5, investingCash: 10000,
                                         includeSampleHistory: true, context: context)
                    }
                    #endif
                }
        } else {
            TabView(selection: $selectedTab) {
                Tab("Начало", systemImage: "house", value: 0) {
                    HomeView()
                }
                Tab("Карти", systemImage: "creditcard", value: 1) {
                    CardsView()
                }
                Tab("Акции", systemImage: "chart.line.uptrend.xyaxis", value: 2) {
                    InvestView()
                }
                Tab("Анализ", systemImage: "chart.pie", value: 3) {
                    AnalyticsView()
                }
                Tab("Профил", systemImage: "person.crop.circle", value: 4) {
                    ProfileView()
                }
            }
            .tint(NoirColor.accent)
            .onChange(of: hideBalances) { _, hidden in
                if hidden { privacyLockOn = true }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background && privacyLockOn { hideBalances = true }
            }
            .task {
                // Recurring buys and price orders run in the background on every tab.
                while !Task.isCancelled {
                    AutomationProcessor.run(context: context)
                    try? await Task.sleep(for: .seconds(3))
                }
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(for: NoirSchema.models, inMemory: true)
}
