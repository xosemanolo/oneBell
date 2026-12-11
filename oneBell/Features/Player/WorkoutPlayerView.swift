import SwiftData
import SwiftUI

/// Floor-readable player. This pass only shows the first movement.
/// Rest, advancing rounds, and writing a `WorkoutLog` come later.
struct WorkoutPlayerView: View {
    let circuit: Circuit

    private var openingStep: CircuitExercise? {
        circuit.orderedSteps.first
    }

    var body: some View {
        VStack(spacing: 28) {
            Text("Round 1 of \(circuit.rounds)")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(openingStep?.exercise?.name ?? circuit.name)
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.35)
            Text(openingStep?.repsLabel ?? "")
                .font(.system(size: 40, weight: .bold, design: .rounded))
            Text("The floor player — rest, advancing rounds, and auto-log — is not built yet.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle(circuit.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
