import SwiftUI

@main
struct NoirApp: App {
    init() {
        NoirFont.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // The approved main theme is black. A light/dark switch comes later in Profile.
                .preferredColorScheme(.dark)
        }
    }
}
