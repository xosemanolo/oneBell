import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.dependencies) private var dependencies
    @Query(sort: [SortDescriptor(\WorkoutLog.performedAt, order: .reverse)])
    private var logs: [WorkoutLog]
    @State private var planNote = "Free plan: unlimited circuits you build, and logging. Generated circuits and Apple Health come with Plus."

    var body: some View {
        NavigationStack {
            Group {
                if logs.isEmpty {
                    ContentUnavailableView(
                        "No workouts yet",
                        systemImage: "clock",
                        description: Text("Finished circuits show up here with the date, rounds, and bell weight.")
                    )
                } else {
                    List(logs) { log in
                        HistoryRow(log: log)
                    }
                }
            }
            .navigationTitle("History")
            .safeAreaInset(edge: .bottom) {
                Text(planNote)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal)
                    .padding(.bottom, 8)
            }
            .task {
                let tier = await dependencies.subscriptions.currentTier()
                planNote = tier == .plus
                    ? "Plus is active."
                    : "Free plan: unlimited circuits you build, and logging. Generated circuits and Apple Health come with Plus."
            }
        }
    }
}

private struct HistoryRow: View {
    let log: WorkoutLog

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(log.circuitName)
                .font(.headline)
            Text(log.performedAt, format: .dateTime.month(.abbreviated).day().year().hour().minute())
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("\(log.bellWeight.formatted) · \(log.roundsCompleted) rounds · \(DurationFormat.clock(log.durationSeconds))")
                .font(.subheadline)
        }
        .padding(.vertical, 4)
    }
}
