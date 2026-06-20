import SwiftUI

@main
struct PrismApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Theme.accent)
                .task {
                    if model.photos.isEmpty { await model.loadSamples() }
                    // `-uiQuery beach` pre-runs a search for screenshots.
                    if let q = UserDefaults.standard.string(forKey: "uiQuery"), !q.isEmpty {
                        model.query = q
                        model.runSearch()
                    }
                }
        }
    }
}
