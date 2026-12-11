import SwiftUI

/// Phone tabs. The workout player is pushed from a circuit, not a tab.
struct RootView: View {
    var body: some View {
        TabView {
            NavigationStack {
                CircuitsListView()
            }
            .tabItem {
                Label("Circuits", systemImage: "figure.strengthtraining.traditional")
            }

            NavigationStack {
                HistoryView()
            }
            .tabItem {
                Label("History", systemImage: "clock")
            }
        }
    }
}

#Preview {
    RootView()
        .modelContainer(ModelContainerFactory.preview)
        .environment(\.appDependencies, .live)
}
