import SwiftUI
import SwiftData

/// Shows onboarding until the user has entered their money, then the 5 tabs (N2: native
/// iOS tab bar, which floats as glass on current iOS).
struct RootView: View {
    @Query private var accounts: [Account]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("hideBalances") private var hideBalances = false
    /// Profile toggle: when on, leaving the app hides the amounts again.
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
                    HomeView(selectedTab: $selectedTab)
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab("Карти", systemImage: "creditcard", value: 1) {
                    CardsView()
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab("Акции", systemImage: "chart.line.uptrend.xyaxis", value: 2) {
                    InvestView()
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab("История", systemImage: "clock", value: 3) {
                    HistoryView()
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
                Tab("Профил", systemImage: "person.crop.circle", value: 4) {
                    ProfileView()
                        .toolbarVisibility(.hidden, for: .tabBar)
                }
            }
            .tint(NoirColor.accent)
            .overlay(alignment: .bottom) {
                NoirTabBar(selection: $selectedTab)
                    .padding(.bottom, 6)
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
