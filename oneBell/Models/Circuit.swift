import Foundation
import SwiftData

/// A named circuit: ordered exercises, a round count, and rest between rounds.
@Model
final class Circuit {
    /// Stable id. The seeded sample uses `circuit.floor-five`. Custom circuits use a UUID string.
    @Attribute(.unique) var catalogID: String
    var name: String
    var rounds: Int
    /// Rest after each completed round, in seconds. Not the rest between exercises.
    var restBetweenRounds: TimeInterval
    var notes: String?
    /// Library samples are false. Circuits the trainer builds, including saved generated ones, are true.
    var isCustom: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \CircuitExercise.circuit)
    var steps: [CircuitExercise] = []

    /// Deleting a circuit keeps the logs. Each log also stores the circuit name.
    @Relationship(deleteRule: .nullify, inverse: \WorkoutLog.circuit)
    var logs: [WorkoutLog] = []

    init(
        catalogID: String = UUID().uuidString,
        name: String,
        rounds: Int,
        restBetweenRounds: TimeInterval,
        notes: String? = nil,
        isCustom: Bool = true,
        createdAt: Date = .now
    ) {
        self.catalogID = catalogID
        self.name = name
        self.rounds = rounds
        self.restBetweenRounds = restBetweenRounds
        self.notes = notes
        self.isCustom = isCustom
        self.createdAt = createdAt
    }

    var orderedSteps: [CircuitExercise] {
        steps.sorted { lhs, rhs in
            if lhs.position != rhs.position {
                return lhs.position < rhs.position
            }
            return lhs.exercise?.name ?? "" < rhs.exercise?.name ?? ""
        }
    }
}
