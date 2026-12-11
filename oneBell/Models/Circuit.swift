import Foundation
import SwiftData

@Model
final class Circuit {
    @Attribute(.unique) var uuid: UUID
    var name: String
    var rounds: Int
    /// Rest after a finished round, before the next one starts. Not the pause between exercises.
    var restBetweenRounds: Int
    var notes: String
    /// True for the built-in sample. User-authored circuits leave this false.
    var isSeeded: Bool
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \CircuitExercise.circuit)
    var steps: [CircuitExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \WorkoutLog.circuit)
    var logs: [WorkoutLog] = []

    init(
        uuid: UUID = UUID(),
        name: String,
        rounds: Int,
        restBetweenRounds: Int,
        notes: String = "",
        isSeeded: Bool = false,
        createdAt: Date = .now
    ) {
        self.uuid = uuid
        self.name = name
        self.rounds = rounds
        self.restBetweenRounds = restBetweenRounds
        self.notes = notes
        self.isSeeded = isSeeded
        self.createdAt = createdAt
    }

    var orderedSteps: [CircuitExercise] {
        steps.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder {
                return lhs.sortOrder < rhs.sortOrder
            }
            return lhs.uuid.uuidString < rhs.uuid.uuidString
        }
    }
}
