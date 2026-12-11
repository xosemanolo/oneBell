import Foundation
import SwiftData

/// A finished circuit. The circuit relationship is optional so deleting the
/// circuit does not delete the history.
@Model
final class WorkoutLog {
    @Attribute(.unique) var id: UUID
    var performedAt: Date
    /// Copied so a log can be relinked or displayed after the circuit is gone.
    var circuitCatalogID: String
    var circuitName: String
    var bellWeightValue: Double
    var bellWeightUnit: MassUnit
    var roundsCompleted: Int
    var roundsPlanned: Int
    var duration: TimeInterval
    var circuit: Circuit?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseResult.log)
    var results: [ExerciseResult] = []

    init(
        id: UUID = UUID(),
        performedAt: Date = .now,
        circuitCatalogID: String,
        circuitName: String,
        bellWeight: BellWeight,
        roundsCompleted: Int,
        roundsPlanned: Int,
        duration: TimeInterval
    ) {
        self.id = id
        self.performedAt = performedAt
        self.circuitCatalogID = circuitCatalogID
        self.circuitName = circuitName
        self.bellWeightValue = bellWeight.value
        self.bellWeightUnit = bellWeight.unit
        self.roundsCompleted = roundsCompleted
        self.roundsPlanned = roundsPlanned
        self.duration = duration
    }

    var bellWeight: BellWeight {
        BellWeight(value: bellWeightValue, unit: bellWeightUnit)
    }

    var orderedResults: [ExerciseResult] {
        results.sorted { lhs, rhs in
            if lhs.position != rhs.position {
                return lhs.position < rhs.position
            }
            return lhs.exerciseName < rhs.exerciseName
        }
    }

    /// Value type for HealthKit and any future sync. Those layers never take a SwiftData model.
    func makeSnapshot() -> WorkoutLogSnapshot {
        WorkoutLogSnapshot(
            id: id,
            performedAt: performedAt,
            duration: duration,
            circuitName: circuitName,
            bellWeightKilograms: bellWeight.kilograms,
            roundsCompleted: roundsCompleted
        )
    }

    /// Writes a log for a finished circuit. Pass `completedReps` in step order, or
    /// leave it nil to record every exercise at its target. The caller saves the context.
    @MainActor
    @discardableResult
    static func record(
        circuit: Circuit,
        bellWeight: BellWeight,
        roundsCompleted: Int,
        duration: TimeInterval,
        performedAt: Date = .now,
        completedReps: [Int]? = nil,
        in context: ModelContext
    ) throws -> WorkoutLog {
        let steps = circuit.orderedSteps
        let reps: [Int]
        if let completedReps {
            guard completedReps.count == steps.count else {
                throw WorkoutLogError.repCountMismatch(expected: steps.count, actual: completedReps.count)
            }
            reps = completedReps
        } else {
            reps = steps.map(\.targetReps)
        }

        let log = WorkoutLog(
            performedAt: performedAt,
            circuitCatalogID: circuit.catalogID,
            circuitName: circuit.name,
            bellWeight: bellWeight,
            roundsCompleted: roundsCompleted,
            roundsPlanned: circuit.rounds,
            duration: duration
        )
        log.circuit = circuit
        context.insert(log)

        for (index, step) in steps.enumerated() {
            let result = ExerciseResult(
                position: step.position,
                exerciseCatalogID: step.exercise?.catalogID,
                exerciseName: step.exercise?.name ?? "Removed exercise",
                targetReps: step.targetReps,
                completedReps: reps[index],
                isUnilateral: step.exercise?.isUnilateral ?? false
            )
            result.exercise = step.exercise
            context.insert(result)
            log.results.append(result)
        }

        return log
    }
}

enum WorkoutLogError: Error, Equatable, Sendable {
    case repCountMismatch(expected: Int, actual: Int)
}

/// Detached copy of a log. Safe to hand to HealthKit or a future backend.
struct WorkoutLogSnapshot: Equatable, Sendable {
    var id: UUID
    var performedAt: Date
    var duration: TimeInterval
    var circuitName: String
    var bellWeightKilograms: Double
    var roundsCompleted: Int
}
