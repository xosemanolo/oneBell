import Foundation
import SwiftData

@Model
final class WorkoutLog {
    @Attribute(.unique) var uuid: UUID
    var performedAt: Date
    /// Kept so a log still reads correctly after its circuit is edited or deleted.
    var circuitName: String
    var roundsCompleted: Int
    var durationSeconds: Int
    var weightValue: Double
    var weightUnit: WeightUnit

    var circuit: Circuit?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseResult.log)
    var results: [ExerciseResult] = []

    init(
        uuid: UUID = UUID(),
        performedAt: Date = .now,
        circuitName: String,
        roundsCompleted: Int,
        durationSeconds: Int,
        bellWeight: BellWeight
    ) {
        self.uuid = uuid
        self.performedAt = performedAt
        self.circuitName = circuitName
        self.roundsCompleted = roundsCompleted
        self.durationSeconds = durationSeconds
        self.weightValue = bellWeight.value
        self.weightUnit = bellWeight.unit
    }

    var bellWeight: BellWeight {
        get { BellWeight(value: weightValue, unit: weightUnit) }
        set {
            weightValue = newValue.value
            weightUnit = newValue.unit
        }
    }

    var orderedResults: [ExerciseResult] {
        results.sorted { lhs, rhs in
            if lhs.sortOrder != rhs.sortOrder {
                return lhs.sortOrder < rhs.sortOrder
            }
            return lhs.uuid.uuidString < rhs.uuid.uuidString
        }
    }
}
