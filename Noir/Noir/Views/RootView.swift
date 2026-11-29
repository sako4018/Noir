import SwiftUI

/// Bottom navigation N2: the native iOS tab bar, which floats as glass on current iOS.
struct RootView: View {
    var body: some View {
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

#Preview {
    RootView()
}
