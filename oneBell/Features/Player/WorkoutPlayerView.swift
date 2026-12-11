import SwiftData
import SwiftUI

/// Placeholder for the floor player. The first exercise is shown large so the
/// layout intent is visible. Timing, advancing, and logging come later.
struct WorkoutPlayerView: View {
    let circuit: Circuit

    private var firstStep: CircuitExercise? {
        circuit.orderedSteps.first
    }

    var body: some View {
        VStack(spacing: 28) {
            Spacer(minLength: 0)

            Text(firstStep?.exercise?.name ?? circuit.name)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.35)
                .accessibilityIdentifier("player.currentExercise")

            if let firstStep {
                Text(WorkoutFormat.reps(firstStep.targetReps, perSide: firstStep.exercise?.isUnilateral == true))
                    .font(.system(size: 40, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Text("Round 1 of \(circuit.rounds)")
                .font(.title2.weight(.semibold))

            Spacer(minLength: 0)

            Text("The floor player will show one move at a time, in type you can read from the ground. Finishing a circuit logs the bell weight, rounds, and duration.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(circuit.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        PlayerPreview()
    }
    .modelContainer(ModelContainerFactory.preview)
    .environment(\.appDependencies, .live)
}

private struct PlayerPreview: View {
    @Query(sort: \Circuit.createdAt) private var circuits: [Circuit]

    var body: some View {
        if let circuit = circuits.first {
            WorkoutPlayerView(circuit: circuit)
        } else {
            ContentUnavailableView("No sample circuit", systemImage: "questionmark")
        }
    }
}
