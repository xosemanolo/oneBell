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
    /// Optional bell for this exercise. Nil when the set was logged without a weight.
    /// The unit is stored as a raw string so the schema does not depend on an enum attribute.
    var weightValue: Double? = nil
    var weightUnitRaw: String? = nil

    var exercise: Exercise?
    var log: WorkoutLog?

    init(
        uuid: UUID = UUID(),
        sortOrder: Int,
        exerciseName: String,
        targetReps: Int,
        isUnilateral: Bool,
        repsByRound: [Int] = [],
        bellWeight: BellWeight? = nil
    ) {
        self.uuid = uuid
        self.sortOrder = sortOrder
        self.exerciseName = exerciseName
        self.targetReps = targetReps
        self.isUnilateral = isUnilateral
        self.repsByRound = repsByRound
        self.weightValue = bellWeight?.value
        self.weightUnitRaw = bellWeight?.unit.rawValue
    }

    var bellWeight: BellWeight? {
        get {
            guard let weightValue, let weightUnitRaw, let unit = WeightUnit(rawValue: weightUnitRaw) else {
                return nil
            }
            return BellWeight(value: weightValue, unit: unit)
        }
        set {
            weightValue = newValue?.value
            weightUnitRaw = newValue?.unit.rawValue
        }
    }
}
