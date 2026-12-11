import Foundation
import SwiftData

/// A kettlebell move, either from the seeded library or created by the trainer.
@Model
final class Exercise {
    /// Stable id. Library rows use slugs such as `kb.snatch`. Custom rows use a UUID string.
    @Attribute(.unique) var catalogID: String
    var name: String
    var movementType: MovementType
    /// When true, the target reps are per side (`10/side`) rather than a single total.
    var isUnilateral: Bool
    var notes: String?
    /// Kept as a string so a later Instagram link does not depend on URL persistence.
    var referenceVideoURL: String?
    var isCustom: Bool
    var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \CircuitExercise.exercise)
    var circuitSteps: [CircuitExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \ExerciseResult.exercise)
    var results: [ExerciseResult] = []

    init(
        catalogID: String = UUID().uuidString,
        name: String,
        movementType: MovementType,
        isUnilateral: Bool,
        notes: String? = nil,
        referenceVideoURL: String? = nil,
        isCustom: Bool = true,
        createdAt: Date = .now
    ) {
        self.catalogID = catalogID
        self.name = name
        self.movementType = movementType
        self.isUnilateral = isUnilateral
        self.notes = notes
        self.referenceVideoURL = referenceVideoURL
        self.isCustom = isCustom
        self.createdAt = createdAt
    }

    var referenceVideo: URL? {
        guard let referenceVideoURL else { return nil }
        return URL(string: referenceVideoURL)
    }
}
