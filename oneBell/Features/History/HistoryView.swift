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
                    VStack(spacing: 16) {
                        ContentUnavailableView(
                            "No workouts yet",
                            systemImage: "clock",
                            description: Text("Finished circuits show up here with the date, rounds, and bell weight.")
                        )
                        Text(planNote)
                            .font(.footnote)
                            .foregroundStyle(Color.oneBellSlate)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                } else {
                    List {
                        ForEach(logs) { log in
                            NavigationLink {
                                HistoryDetailView(log: log)
                            } label: {
                                HistoryRow(log: log)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                        Section {
                            Text(planNote)
                                .font(.footnote)
                                .foregroundStyle(Color.oneBellSlate)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .listRowBackground(Color.clear)
                    }
                    .oneBellList()
                    .listRowSpacing(12)
                }
            }
            .oneBellScreen()
            .navigationTitle("History")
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
                .foregroundStyle(Color.oneBellNavy)
            Text(log.performedAt, format: .dateTime.month(.abbreviated).day().year().hour().minute())
                .font(.subheadline)
                .foregroundStyle(Color.oneBellSlate)
            Text(detailLine)
                .font(.subheadline)
                .foregroundStyle(Color.oneBellSlate)
        }
        .oneBellCard()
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
                                .foregroundStyle(Color.oneBellNavy)
                            Spacer()
                            if let weight = result.bellWeight {
                                Text(weight.formatted)
                                    .foregroundStyle(Color.oneBellSlate)
                            }
                        }
                        Text(repsLine(result))
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(Color.oneBellSlate)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
        .oneBellList()
        .oneBellScreen()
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
