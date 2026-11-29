import SwiftUI
import SwiftData

@main
struct NoirApp: App {
    @AppStorage("appearance") private var appearance: Appearance = .dark

    private let container: ModelContainer = {
        do {
            return try ModelContainer(for: Schema(NoirSchema.models))
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    init() {
        NoirFont.register()
        MarketSimulator.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(appearance.colorScheme)
        }
        .modelContainer(container)
    }
}
