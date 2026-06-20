import SwiftUI

struct RootView: View {
    @EnvironmentObject var model: AppModel
    @State private var selection = UserDefaults.standard.integer(forKey: "uiTab")

    var body: some View {
        TabView(selection: $selection) {
            SearchView()
                .tabItem { Label("Search", systemImage: "magnifyingglass") }
                .tag(0)
            SmartAlbumsView()
                .tabItem { Label("Smart Albums", systemImage: "square.stack.3d.up") }
                .tag(1)
        }
    }
}
