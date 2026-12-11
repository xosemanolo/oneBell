import Foundation
import SwiftData

@MainActor
final class SwiftDataExerciseStore: ExerciseStoring {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    func create(_ draft: ExerciseDraft) throws -> ExerciseSnapshot {
        let name = try ExerciseName.canonical(draft.name)
        let referenceVideoURL = try ReferenceLink.parse(draft.referenceVideoURL)?.absoluteString
        try rejectDuplicate(name, ignoring: nil)

        let exercise = Exercise(
            name: name,
            movementType: draft.movementType,
            isUnilateral: draft.isUnilateral,
            notes: draft.notes,
            referenceVideoURL: referenceVideoURL,
            isCustom: draft.isCustom
        )
        context.insert(exercise)
        try context.save()
        return exercise.snapshot()
    }

    func rename(exerciseID: UUID, to name: String) throws -> ExerciseSnapshot {
        let name = try ExerciseName.canonical(name)
        guard let exercise = try exercise(id: exerciseID) else {
            throw ExerciseStoreError.missingExercise
        }
        try rejectDuplicate(name, ignoring: exercise.uuid)
        exercise.name = name
        try context.save()
        return exercise.snapshot()
    }

    private func rejectDuplicate(_ name: String, ignoring exerciseID: UUID?) throws {
        let key = ExerciseName.key(name)
        let collision = try context.fetch(FetchDescriptor<Exercise>()).first { exercise in
            if exercise.uuid == exerciseID {
                return false
            }
            return ExerciseName.key(exercise.name) == key
        }
        if collision != nil {
            throw ExerciseStoreError.duplicateName(name)
        }
    }

    private func exercise(id: UUID) throws -> Exercise? {
        try context.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == id }
    }
}
