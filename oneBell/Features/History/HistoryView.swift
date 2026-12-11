import SwiftData
import SwiftUI

/// Lists logs when they exist. The player does not write logs yet, so a fresh
/// install shows the empty state.
struct HistoryView: View {
    @Query(sort: \WorkoutLog.performedAt, order: .reverse) private var logs: [WorkoutLog]

    var body: some View {
        Group {
            if logs.isEmpty {
                ContentUnavailableView(
                    "No workouts yet",
                    systemImage: "clock"
                ) {
                    Text("When you finish a circuit, the log lands here with the bell weight, rounds, and duration.")
                }
            } else {
                List(logs) { log in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(log.circuitName)
                            .font(.headline)
                        Text("\(log.bellWeight.displayText) · \(WorkoutFormat.rounds(log.roundsCompleted)) · \(WorkoutFormat.duration(log.duration))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(log.performedAt, format: .dateTime.month().day().year().hour().minute())
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding(.vertical, 2)
                    .accessibilityIdentifier("history.row.\(log.id.uuidString)")
                }
            }
        }
        .navigationTitle("History")
        .accessibilityIdentifier("history.list")
    }
}

#Preview("Empty") {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(ModelContainerFactory.preview)
    .environment(\.appDependencies, .live)
}

#Preview("With a log") {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(LoggedHistoryPreview.container)
    .environment(\.appDependencies, .live)
}

private enum LoggedHistoryPreview {
    @MainActor
    static let container: ModelContainer = {
        let container = ModelContainerFactory.preview
        let context = container.mainContext
        guard let circuit = try? ModelLookup.circuit(catalogID: SampleCircuits.floorFive.id, in: context) else {
            return container
        }
        _ = try? WorkoutLog.record(
            circuit: circuit,
            bellWeight: BellWeight(value: 24, unit: .kilograms),
            roundsCompleted: 3,
            duration: 30 * 60,
            in: context
        )
        try? context.save()
        return container
    }()
}
