import Foundation
import SwiftData

/// One prescribed slot in a circuit. Order is `sortOrder`, not the relationship array order.
@Model
final class CircuitExercise {
    @Attribute(.unique) var uuid: UUID
    /// Position in the circuit. The builder rewrites these to 0, 1, 2… after a move or delete.
    var sortOrder: Int
    /// Reps per round. Per side when `resolvedCountsPerSide` is true.
    var targetReps: Int
    /// Nil on older rows: fall back to the exercise's unilateral flag.
    var countsPerSide: Bool? = nil

    var circuit: Circuit?
    var exercise: Exercise?

    init(
        uuid: UUID = UUID(),
        sortOrder: Int,
        targetReps: Int,
        countsPerSide: Bool? = nil
    ) {
        self.uuid = uuid
        self.sortOrder = sortOrder
        self.targetReps = targetReps
        self.countsPerSide = countsPerSide
    }

    var resolvedCountsPerSide: Bool {
        countsPerSide ?? exercise?.isUnilateral ?? false
    }

    var repsLabel: String {
        RepsFormat.label(reps: targetReps, isUnilateral: resolvedCountsPerSide)
    }
}
