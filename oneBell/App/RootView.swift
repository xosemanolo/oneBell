import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var phase: Phase = .loading

    var body: some View {
        Group {
            switch phase {
            case .loading:
                ProgressView("Loading")
            case .ready:
                TabView {
                    CircuitsListView()
                        .tabItem {
                            Label("Circuits", systemImage: "list.bullet")
                        }
                    HistoryView()
                        .tabItem {
                            Label("History", systemImage: "clock")
                        }
                }
            case .failed(let message):
                ContentUnavailableView(
                    "Couldn't open oneBell",
                    systemImage: "exclamationmark.triangle",
                    description: Text(message)
                )
            }
        }
        .task {
            start()
        }
    }

    private func start() {
        guard case .loading = phase else { return }
        do {
            try SeedService.seedIfNeeded(in: modelContext)
            // A failed read should show up at launch, before someone finishes a workout.
            _ = try SwiftDataWorkoutLogStore(context: modelContext).recent(limit: 1)
            phase = .ready
        } catch {
            phase = .failed(error.localizedDescription)
        }
    }
}

private enum Phase {
    case loading
    case ready
    case failed(String)
}
