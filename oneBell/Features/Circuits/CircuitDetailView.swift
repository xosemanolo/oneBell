import SwiftData
import SwiftUI

struct CircuitDetailView: View {
    let circuit: Circuit
    var onWorkoutFinished: (Bool) -> Void = { _ in }

    var body: some View {
        List {
            Section {
                LabeledContent("Rounds", value: "\(circuit.rounds)")
                LabeledContent("Rest between rounds", value: DurationFormat.clock(circuit.restBetweenRounds))
            }
            Section("Exercises") {
                ForEach(circuit.orderedSteps) { step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(step.sortOrder + 1)")
                            .font(.caption.weight(.bold))
                            .foregroundStyle(.secondary)
                            .frame(width: 20, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.exercise?.name ?? "Removed exercise")
                            Text(step.exercise?.movementType.title ?? "")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if let notes = step.exercise?.notes, !notes.isEmpty {
                                Text(notes)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 12)
                        Text(step.repsLabel)
                            .font(.body.monospacedDigit().weight(.semibold))
                    }
                    .padding(.vertical, 2)
                }
            }
            if !circuit.notes.isEmpty {
                Section("Notes") {
                    Text(circuit.notes)
                }
            }
        }
        .navigationTitle(circuit.name)
        .safeAreaInset(edge: .bottom) {
            NavigationLink {
                WorkoutPlayerView(circuit: circuit, onFinished: onWorkoutFinished)
            } label: {
                Text("Start workout")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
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
