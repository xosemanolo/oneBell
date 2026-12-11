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
    /// False when the session was saved with no bell weight. Existing logs default to true.
    var didRecordWeight: Bool = true
    /// Apple Health workout written for this log. Nil until a save succeeds. Optional so existing stores migrate.
    var healthWorkoutID: UUID? = nil

    var circuit: Circuit?

    @Relationship(deleteRule: .cascade, inverse: \ExerciseResult.log)
    var results: [ExerciseResult] = []

    init(
        uuid: UUID = UUID(),
        performedAt: Date = .now,
        circuitName: String,
        roundsCompleted: Int,
        durationSeconds: Int,
        bellWeight: BellWeight?
    ) {
        self.uuid = uuid
        self.performedAt = performedAt
        self.circuitName = circuitName
        self.roundsCompleted = roundsCompleted
        self.durationSeconds = durationSeconds
        if let bellWeight, bellWeight.value > 0 {
            self.weightValue = bellWeight.value
            self.weightUnit = bellWeight.unit
            self.didRecordWeight = true
        } else {
            self.weightValue = 0
            self.weightUnit = .kilograms
            self.didRecordWeight = false
        }
    }

    var bellWeight: BellWeight {
        get { BellWeight(value: weightValue, unit: weightUnit) }
        set {
            weightValue = newValue.value
            weightUnit = newValue.unit
        }
    }

    /// One weight if every completed exercise used it, "Mixed" when they differ, otherwise the log-level weight.
    var weightSummary: String? {
        let completed = orderedResults.filter { !$0.repsByRound.isEmpty }
        let weights = completed.map(\.bellWeight)
        let present = weights.compactMap { $0 }
        if !completed.isEmpty {
            if present.isEmpty {
                return didRecordWeight && weightValue > 0 ? bellWeight.formatted : nil
            }
            if present.count != weights.count || Set(present).count > 1 {
                return "Mixed"
            }
            return present[0].formatted
        }
        return didRecordWeight && weightValue > 0 ? bellWeight.formatted : nil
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
