import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.dependencies) private var dependencies
    @Query(sort: [SortDescriptor(\WorkoutLog.performedAt, order: .reverse)])
    private var logs: [WorkoutLog]
    @State private var planNote = "Free plan: unlimited circuits you build, and logging. Generated circuits and Apple Health come with Plus."
    @State private var showingSettings = false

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
                        HistoryTotalsCard(logs: logs)
                            .oneBellAppear(index: 0)
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 6, trailing: 16))
                        ForEach(Array(logs.enumerated()), id: \.element.uuid) { index, log in
                            NavigationLink {
                                HistoryDetailView(log: log)
                            } label: {
                                HistoryRow(log: log)
                                    .oneBellAppear(index: index + 1)
                            }
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings")
                }
            }
            .sheet(isPresented: $showingSettings) {
                NavigationStack {
                    HealthSettingsView()
                }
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

private struct HistoryTotalsCard: View {
    let logs: [WorkoutLog]

    private var rounds: Int { logs.reduce(0) { $0 + $1.roundsCompleted } }
    private var seconds: Int { logs.reduce(0) { $0 + $1.durationSeconds } }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            OneBellStatValue(value: "\(logs.count)", caption: "Workouts")
            OneBellStatValue(value: "\(rounds)", caption: "Rounds")
            OneBellStatValue(value: DurationFormat.clock(seconds), caption: "Time")
        }
        .oneBellCard()
    }
}

private struct HistoryRow: View {
    let log: WorkoutLog

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            OneBellIconTile(systemName: "clock.fill")
            VStack(alignment: .leading, spacing: 8) {
                Text(log.circuitName)
                    .font(OneBellFont.cardTitle)
                    .foregroundStyle(Color.oneBellNavy)
                Text(log.performedAt, format: .dateTime.month(.abbreviated).day().year().hour().minute())
                    .font(.subheadline)
                    .foregroundStyle(Color.oneBellSlate)
                HStack(spacing: 6) {
                    OneBellPill(text: DurationFormat.roundsAccessibility(log.roundsCompleted))
                    OneBellPill(text: DurationFormat.clock(log.durationSeconds))
                    if let weight = log.weightSummary {
                        OneBellPill(text: weight)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .oneBellCard()
    }
}

private struct HistoryDetailView: View {
    let log: WorkoutLog

    var body: some View {
        List {
            Section {
                LabeledContent("Rounds") {
                    Text(log.roundsCompleted, format: .number)
                        .contentTransition(.numericText())
                        .monospacedDigit()
                }
                LabeledContent("Duration") {
                    Text(DurationFormat.clock(log.durationSeconds))
                        .contentTransition(.numericText())
                        .monospacedDigit()
                }
                if let weight = log.weightSummary {
                    LabeledContent("Bell", value: weight)
                }
            }
            Section {
                ForEach(log.orderedResults) { result in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(result.exerciseName)
                                .font(OneBellFont.cardTitle)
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
            } header: {
                Text("Exercises")
                    .font(OneBellFont.section)
                    .foregroundStyle(Color.oneBellNavy)
                    .textCase(nil)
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
