import Foundation
import SwiftData

/// Value types passed across service boundaries.
/// SwiftData models stay on device. HealthKit, StoreKit, the generator, and a future
/// backend should depend on these snapshots so those layers can be added without
/// rewriting the screens or the persistence models.

struct ExerciseSnapshot: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var movementType: MovementType
    var isUnilateral: Bool
    var notes: String?
    var referenceVideoURL: String?
    var isCustom: Bool
}

struct CircuitStepSnapshot: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var sortOrder: Int
    var exerciseID: UUID?
    var exerciseName: String
    var targetReps: Int
    var isUnilateral: Bool
}

struct CircuitSnapshot: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var name: String
    var rounds: Int
    var restBetweenRounds: Int
    var notes: String
    var isSeeded: Bool
    var steps: [CircuitStepSnapshot]
}

struct ExerciseResultSnapshot: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var sortOrder: Int
    var exerciseID: UUID?
    var exerciseName: String
    var targetReps: Int
    var repsByRound: [Int]
    var isUnilateral: Bool
    var bellWeight: BellWeight?
}

struct WorkoutLogSnapshot: Codable, Hashable, Identifiable, Sendable {
    var id: UUID
    var performedAt: Date
    var circuitID: UUID?
    var circuitName: String
    var roundsCompleted: Int
    var durationSeconds: Int
    var bellWeight: BellWeight
    var didRecordWeight: Bool
    var healthWorkoutID: UUID? = nil
    var results: [ExerciseResultSnapshot]
}

struct ExerciseResultDraft: Codable, Hashable, Sendable {
    var exerciseID: UUID?
    var exerciseName: String
    var sortOrder: Int
    var targetReps: Int
    var repsByRound: [Int]
    var isUnilateral: Bool
    var bellWeight: BellWeight? = nil
}

struct WorkoutLogDraft: Codable, Hashable, Sendable {
    var circuitID: UUID?
    var circuitName: String
    var performedAt: Date
    var roundsCompleted: Int
    var durationSeconds: Int
    /// Nil when the workout has no single bell weight (none entered, or exercises disagreed).
    var bellWeight: BellWeight?
    var results: [ExerciseResultDraft]

    func validate() throws {
        if let bellWeight, bellWeight.value <= 0 {
            throw LogValidationError.nonPositiveWeight
        }
        if durationSeconds < 0 {
            throw LogValidationError.negativeDuration
        }
        if roundsCompleted < 0 {
            throw LogValidationError.negativeRounds
        }
        let repsAreValid = results.allSatisfy { result in
            result.targetReps >= 0 && result.repsByRound.allSatisfy { $0 >= 0 }
        }
        if !repsAreValid {
            throw LogValidationError.negativeReps
        }
    }
}

enum LogValidationError: Error, Equatable {
    case nonPositiveWeight
    case negativeDuration
    case negativeRounds
    case negativeReps
}

extension Exercise {
    func snapshot() -> ExerciseSnapshot {
        ExerciseSnapshot(
            id: uuid,
            name: name,
            movementType: movementType,
            isUnilateral: isUnilateral,
            notes: notes,
            referenceVideoURL: referenceVideoURL,
            isCustom: isCustom
        )
    }
}

extension CircuitExercise {
    func snapshot() -> CircuitStepSnapshot {
        CircuitStepSnapshot(
            id: uuid,
            sortOrder: sortOrder,
            exerciseID: exercise?.uuid,
            exerciseName: exercise?.name ?? "Removed exercise",
            targetReps: targetReps,
            isUnilateral: exercise?.isUnilateral ?? false
        )
    }
}

extension Circuit {
    func snapshot() -> CircuitSnapshot {
        CircuitSnapshot(
            id: uuid,
            name: name,
            rounds: rounds,
            restBetweenRounds: restBetweenRounds,
            notes: notes,
            isSeeded: isSeeded,
            steps: orderedSteps.map { $0.snapshot() }
        )
    }
}

extension ExerciseResult {
    func snapshot() -> ExerciseResultSnapshot {
        ExerciseResultSnapshot(
            id: uuid,
            sortOrder: sortOrder,
            exerciseID: exercise?.uuid,
            exerciseName: exerciseName,
            targetReps: targetReps,
            repsByRound: repsByRound,
            isUnilateral: isUnilateral,
            bellWeight: bellWeight
        )
    }
}

extension WorkoutLog {
    func snapshot() -> WorkoutLogSnapshot {
        WorkoutLogSnapshot(
            id: uuid,
            performedAt: performedAt,
            circuitID: circuit?.uuid,
            circuitName: circuitName,
            roundsCompleted: roundsCompleted,
            durationSeconds: durationSeconds,
            bellWeight: bellWeight,
            didRecordWeight: didRecordWeight,
            healthWorkoutID: healthWorkoutID,
            results: orderedResults.map { $0.snapshot() }
        )
    }
}
