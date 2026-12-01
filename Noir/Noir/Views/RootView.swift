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
    /// A PIN exists (login like a bank app, 2026-11-30).
    @AppStorage(AppLock.pinSetKey) private var pinSet = false
    /// Debug/screenshots: `-skipLock YES` opens without the lock screen.
    @State private var isUnlocked = Self.skipLock

    private static var skipLock: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "skipLock")
        #else
        false
        #endif
    }

    var body: some View {
        content
            .onChange(of: scenePhase) { _, phase in
                guard phase == .background else { return }
                if privacyLockOn { hideBalances = true }
                // Leaving the app locks it again.
                if pinSet && !Self.skipLock { isUnlocked = false }
            }
    }

    @ViewBuilder
    private var content: some View {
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
        } else if !pinSet {
            CreatePinView { withAnimation(.easeOut(duration: 0.35)) { isUnlocked = true } }
                .transition(.opacity)
        } else if !isUnlocked {
            LockScreen { withAnimation(.easeOut(duration: 0.35)) { isUnlocked = true } }
                .transition(.opacity)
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
