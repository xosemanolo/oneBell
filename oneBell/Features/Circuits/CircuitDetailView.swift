import SwiftData
import SwiftUI

struct CircuitDetailView: View {
    let circuit: Circuit

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(WorkoutFormat.rounds(circuit.rounds)) · \(WorkoutFormat.restBetweenRounds(circuit.restBetweenRounds))")
                    if let notes = circuit.notes, !notes.isEmpty {
                        Text(notes)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            Section("Exercises") {
                ForEach(circuit.orderedSteps) { step in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text("\(step.position + 1)")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                            .frame(width: 24, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(step.exercise?.name ?? "Removed exercise")
                            if let movement = step.exercise?.movementType.title {
                                Text(movement)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer(minLength: 8)
                        Text(WorkoutFormat.reps(step.targetReps, perSide: step.exercise?.isUnilateral == true))
                            .font(.headline)
                            .monospacedDigit()
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .navigationTitle(circuit.name)
        .navigationBarTitleDisplayMode(.large)
        .safeAreaInset(edge: .bottom) {
            NavigationLink {
                WorkoutPlayerView(circuit: circuit)
            } label: {
                Text("Start workout")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding()
            .accessibilityIdentifier("circuit.start")
        }
    }
}

#Preview {
    NavigationStack {
        CircuitDetailPreview()
    }
    .modelContainer(ModelContainerFactory.preview)
    .environment(\.appDependencies, .live)
}

private struct CircuitDetailPreview: View {
    @Query(sort: \Circuit.createdAt) private var circuits: [Circuit]

    var body: some View {
        if let circuit = circuits.first {
            CircuitDetailView(circuit: circuit)
        } else {
            ContentUnavailableView("No sample circuit", systemImage: "questionmark")
        }
    }
}
