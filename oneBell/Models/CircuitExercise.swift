import Foundation
import SwiftData

/// One prescribed slot in a circuit. Order is `sortOrder`, not the relationship array order.
@Model
final class CircuitExercise {
    @Attribute(.unique) var uuid: UUID
    var sortOrder: Int
    /// Reps per round. Per side when the linked exercise is unilateral.
    var targetReps: Int

    var circuit: Circuit?
    var exercise: Exercise?

    init(
        uuid: UUID = UUID(),
        sortOrder: Int,
        targetReps: Int
    ) {
        self.uuid = uuid
        self.sortOrder = sortOrder
        self.targetReps = targetReps
    }

    var repsLabel: String {
        RepsFormat.label(reps: targetReps, isUnilateral: exercise?.isUnilateral ?? false)
    }
}
