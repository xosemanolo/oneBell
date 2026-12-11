import Foundation

enum ExerciseStoreError: Error, Equatable, LocalizedError {
    case emptyName
    /// `name` is the trimmed value that collided with an exercise already on the phone.
    case duplicateName(String)
    case missingExercise

    var errorDescription: String? {
        switch self {
        case .emptyName:
            "Exercise name can't be empty."
        case .duplicateName(let name):
            "An exercise named \(name) already exists."
        case .missingExercise:
            "That exercise is no longer on this phone."
        }
    }
}

struct ExerciseDraft: Hashable, Sendable {
    var name: String
    var movementType: MovementType
    var isUnilateral: Bool
    var notes: String?
    var referenceVideoURL: String?
    var isCustom: Bool

    init(
        name: String,
        movementType: MovementType,
        isUnilateral: Bool,
        notes: String? = nil,
        referenceVideoURL: String? = nil,
        isCustom: Bool = true
    ) {
        self.name = name
        self.movementType = movementType
        self.isUnilateral = isUnilateral
        self.notes = notes
        self.referenceVideoURL = referenceVideoURL
        self.isCustom = isCustom
    }
}

enum ExerciseName {
    /// Trimmed name, original casing kept. Empty after trimming is rejected.
    static func canonical(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ExerciseStoreError.emptyName }
        return trimmed
    }

    /// Comparison key: trimmed, case-insensitive, independent of the phone's locale.
    static func key(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased(with: Locale(identifier: "en_US_POSIX"))
    }
}

/// Creates and renames exercises. The editor will call this; screens still read with `@Query`.
@MainActor
protocol ExerciseStoring {
    func create(_ draft: ExerciseDraft) throws -> ExerciseSnapshot
    func rename(exerciseID: UUID, to name: String) throws -> ExerciseSnapshot
}
