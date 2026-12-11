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
                        NavigationLink {
                            HistoryDetailView(log: log)
                        } label: {
                            HistoryRow(log: log)
                        }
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
            Text(detailLine)
                .font(.subheadline)
        }
        .padding(.vertical, 4)
    }

    private var detailLine: String {
        let rounds = "\(log.roundsCompleted) rounds"
        let duration = DurationFormat.clock(log.durationSeconds)
        if let weight = log.weightSummary {
            return "\(weight) · \(rounds) · \(duration)"
        }
        return "\(rounds) · \(duration)"
    }
}

private struct HistoryDetailView: View {
    let log: WorkoutLog

    var body: some View {
        List {
            Section {
                LabeledContent("Rounds", value: "\(log.roundsCompleted)")
                LabeledContent("Duration", value: DurationFormat.clock(log.durationSeconds))
                if let weight = log.weightSummary {
                    LabeledContent("Bell", value: weight)
                }
            }
            Section("Exercises") {
                ForEach(log.orderedResults) { result in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(result.exerciseName)
                            Spacer()
                            if let weight = result.bellWeight {
                                Text(weight.formatted)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Text(repsLine(result))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .navigationTitle(log.circuitName)
    }

    private func repsLine(_ result: ExerciseResult) -> String {
        let numbers = result.repsByRound.map(String.init).joined(separator: ", ")
        if result.isUnilateral {
            return "\(numbers) per side"
        }
        return numbers
    }
}
