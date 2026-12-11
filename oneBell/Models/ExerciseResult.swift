import Foundation
import SwiftData

/// What happened for one exercise in a logged session.
/// `repsByRound` uses the same counting as the prescription: per side when `isUnilateral` is true.
@Model
final class ExerciseResult {
    @Attribute(.unique) var uuid: UUID
    var sortOrder: Int
    var exerciseName: String
    var targetReps: Int
    var isUnilateral: Bool
    var repsByRound: [Int]

    var exercise: Exercise?
    var log: WorkoutLog?

    init(
        uuid: UUID = UUID(),
        sortOrder: Int,
        exerciseName: String,
        targetReps: Int,
        isUnilateral: Bool,
        repsByRound: [Int] = []
    ) {
        self.uuid = uuid
        self.sortOrder = sortOrder
        self.exerciseName = exerciseName
        self.targetReps = targetReps
        self.isUnilateral = isUnilateral
        self.repsByRound = repsByRound
    }
}
