import Foundation
import SwiftData

@Model
final class Exercise {
    @Attribute(.unique) var uuid: UUID
    /// Display name. Case-insensitive uniqueness, ignoring surrounding whitespace, is
    /// enforced by `SwiftDataExerciseStore`. A SwiftData `@Attribute(.unique)` upserts
    /// instead of rejecting the second insert, so the name is not unique at the store level.
    var name: String
    var movementType: MovementType
    /// When true, `targetReps` on a circuit step is counted per side.
    var isUnilateral: Bool
    var notes: String?
    /// Optional http or https clip, such as an Instagram reel. Opened in Safari from the detail screen and the player.
    var referenceVideoURL: String?
    var isCustom: Bool
    var createdAt: Date

    @Relationship(deleteRule: .nullify, inverse: \CircuitExercise.exercise)
    var steps: [CircuitExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \ExerciseResult.exercise)
    var results: [ExerciseResult] = []

    init(
        uuid: UUID = UUID(),
        name: String,
        movementType: MovementType,
        isUnilateral: Bool,
        notes: String? = nil,
        referenceVideoURL: String? = nil,
        isCustom: Bool = false,
        createdAt: Date = .now
    ) {
        self.uuid = uuid
        self.name = name
        self.movementType = movementType
        self.isUnilateral = isUnilateral
        self.notes = notes
        self.referenceVideoURL = referenceVideoURL
        self.isCustom = isCustom
        self.createdAt = createdAt
    }

    var referenceVideo: URL? {
        get { referenceVideoURL.flatMap(URL.init(string:)) }
        set { referenceVideoURL = newValue?.absoluteString }
    }
}
