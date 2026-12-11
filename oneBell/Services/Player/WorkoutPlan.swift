import Foundation
import SwiftData

/// The prescription the player runs. Copied from a circuit so the session does not touch SwiftData.
struct WorkoutPlan: Equatable, Sendable {
    struct Step: Equatable, Sendable, Identifiable {
        var id: UUID
        var exerciseID: UUID?
        var name: String
        var targetReps: Int
        var isUnilateral: Bool
        var prefilledWeight: BellWeight?
        var referenceVideoURL: String? = nil

        var watchURL: URL? {
            ReferenceLink.url(from: referenceVideoURL)
        }
    }

    var circuitID: UUID?
    var circuitName: String
    var rounds: Int
    var restSeconds: Int
    var steps: [Step]

    @MainActor
    static func make(circuit: Circuit, weight: (UUID) -> BellWeight?) -> WorkoutPlan {
        WorkoutPlan(
            circuitID: circuit.uuid,
            circuitName: circuit.name,
            rounds: CircuitLimits.clampedRounds(circuit.rounds),
            restSeconds: CircuitLimits.clampedRest(circuit.restBetweenRounds),
            steps: circuit.orderedSteps.map { step in
                let exerciseID = step.exercise?.uuid
                return Step(
                    id: step.uuid,
                    exerciseID: exerciseID,
                    name: step.exercise?.name ?? "Removed exercise",
                    targetReps: StepLimits.clampedReps(step.targetReps),
                    isUnilateral: step.resolvedCountsPerSide,
                    prefilledWeight: exerciseID.flatMap(weight),
                    referenceVideoURL: step.exercise?.referenceVideoURL
                )
            }
        )
    }
}
