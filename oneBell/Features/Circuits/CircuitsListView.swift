import SwiftData
import SwiftUI

struct CircuitsListView: View {
    @Query(sort: \Circuit.createdAt) private var circuits: [Circuit]

    var body: some View {
        Group {
            if circuits.isEmpty {
                ContentUnavailableView(
                    "No circuits yet",
                    systemImage: "figure.strengthtraining.traditional"
                ) {
                    Text("Circuits you build will show up here. The sample circuit is added the first time oneBell opens its store.")
                }
            } else {
                List {
                    Section {
                        ForEach(circuits) { circuit in
                            NavigationLink {
                                CircuitDetailView(circuit: circuit)
                            } label: {
                                CircuitRow(circuit: circuit)
                            }
                            .accessibilityIdentifier("circuit.row.\(circuit.catalogID)")
                        }
                    } footer: {
                        Text("The sample circuit is seeded on first launch. Circuits you create will show up here too.")
                    }
                }
            }
        }
        .navigationTitle("Circuits")
        .accessibilityIdentifier("circuits.list")
    }
}

private struct CircuitRow: View {
    let circuit: Circuit

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(circuit.name)
                    .font(.headline)
                Spacer(minLength: 8)
                if !circuit.isCustom {
                    Text("Sample")
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(.quaternary, in: Capsule())
                }
            }
            Text(summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var summary: String {
        let rounds = WorkoutFormat.rounds(circuit.rounds)
        let exercises = circuit.orderedSteps.count == 1
            ? "1 exercise"
            : "\(circuit.orderedSteps.count) exercises"
        let rest = WorkoutFormat.restBetweenRounds(circuit.restBetweenRounds)
        return "\(rounds) · \(exercises) · \(rest)"
    }
}

#Preview {
    NavigationStack {
        CircuitsListView()
    }
    .modelContainer(ModelContainerFactory.preview)
    .environment(\.appDependencies, .live)
}
