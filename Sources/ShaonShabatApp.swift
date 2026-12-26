import SwiftUI

@main
struct ShaonShabatApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(store)
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .tint(.sunrise)
                .onChange(of: phase, initial: true) { _, p in
                    if p == .active { Task { await store.refresh() } }
                }
        }
    }
}
