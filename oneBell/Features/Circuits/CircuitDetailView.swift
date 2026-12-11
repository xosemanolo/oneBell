import SwiftData
import SwiftUI

struct CircuitDetailView: View {
    let circuit: Circuit
    var onWorkoutFinished: (Bool) -> Void = { _ in }

    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                settings
                exercises
                if !circuit.notes.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Notes")
                            .font(.headline)
                        Text(circuit.notes)
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(circuit.name)
        .onAppear {
            circuit.rounds = CircuitLimits.clampedRounds(circuit.rounds)
            circuit.restBetweenRounds = CircuitLimits.clampedRest(circuit.restBetweenRounds)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NavigationLink {
                WorkoutPlayerView(circuit: circuit, onFinished: onWorkoutFinished)
            } label: {
                Text("Start workout")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding()
            .background(.bar)
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 12) {
            Stepper(value: roundsBinding, in: CircuitLimits.rounds) {
                settingRow("Rounds", value: "\(circuit.rounds)")
            }
            Stepper(
                value: restBinding,
                in: CircuitLimits.restSeconds,
                step: CircuitLimits.restStep
            ) {
                settingRow(
                    "Rest between rounds",
                    value: DurationFormat.countdown(TimeInterval(circuit.restBetweenRounds))
                )
            }
        }
    }

    private var exercises: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Exercises")
                .font(.headline)
            ForEach(circuit.orderedSteps) { step in
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Text("\(step.sortOrder + 1)")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 24, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.exercise?.name ?? "Removed exercise")
                            .font(.body)
                        Text(step.exercise?.movementType.title ?? "")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if let notes = step.exercise?.notes, !notes.isEmpty {
                            Text(notes)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(step.repsLabel)
                        .font(.body.monospacedDigit().weight(.semibold))
                }
                .padding(.vertical, 4)
            }
        }
    }

    private func settingRow(_ title: String, value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
            Spacer(minLength: 12)
            Text(value)
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }

    private var roundsBinding: Binding<Int> {
        Binding(
            get: { circuit.rounds },
            set: { newValue in
                circuit.rounds = CircuitLimits.clampedRounds(newValue)
                try? modelContext.save()
            }
        )
    }

    private var restBinding: Binding<Int> {
        Binding(
            get: { circuit.restBetweenRounds },
            set: { newValue in
                circuit.restBetweenRounds = CircuitLimits.clampedRest(newValue)
                try? modelContext.save()
            }
        )
    }
}

#Preview("Circuit") {
    CircuitDetailPreview()
        .modelContainer(PreviewStore.container)
}

@MainActor
private struct CircuitDetailPreview: View {
    @Query(sort: [SortDescriptor(\Circuit.name)]) private var circuits: [Circuit]

    var body: some View {
        NavigationStack {
            if let circuit = circuits.first {
                CircuitDetailView(circuit: circuit)
            } else {
                ProgressView()
            }
        }
    }
}
