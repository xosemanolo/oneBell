import Foundation
import SwiftData

/// What happened for one exercise in a logged workout.
///
/// `targetReps` is the circuit's per-round target. `completedReps` is the reps
/// recorded against that target (per side when `isUnilateral` is true). Rounds
/// live on the workout log, not on each result.
@Model
final class ExerciseResult {
    var position: Int
    var exerciseCatalogID: String?
    /// Copied at log time so history still reads correctly if the exercise changes.
    var exerciseName: String
    var targetReps: Int
    var completedReps: Int
    var isUnilateral: Bool
    var log: WorkoutLog?
    var exercise: Exercise?

    init(
        position: Int,
        exerciseCatalogID: String?,
        exerciseName: String,
        targetReps: Int,
        completedReps: Int,
        isUnilateral: Bool
    ) {
        self.position = position
        self.exerciseCatalogID = exerciseCatalogID
        self.exerciseName = exerciseName
        self.targetReps = targetReps
        self.completedReps = completedReps
        self.isUnilateral = isUnilateral
    }
}
