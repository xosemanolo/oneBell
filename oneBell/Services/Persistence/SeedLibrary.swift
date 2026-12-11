import Foundation
import SwiftData

/// Inserts the exercise library and sample circuit when their catalog ids are missing.
/// Existing rows are left alone, including trainer edits to the sample.
@MainActor
enum SeedLibrary {
    static func seedIfNeeded(in context: ModelContext) throws {
        for seed in ExerciseCatalog.all {
            if try ModelLookup.exercise(catalogID: seed.catalogID, in: context) == nil {
                context.insert(
                    Exercise(
                        catalogID: seed.catalogID,
                        name: seed.name,
                        movementType: seed.movementType,
                        isUnilateral: seed.isUnilateral,
                        notes: seed.notes,
                        referenceVideoURL: seed.referenceVideoURL,
                        isCustom: false
                    )
                )
            }
        }
        try context.save()

        for draft in SampleCircuits.all {
            if try ModelLookup.circuit(catalogID: draft.id, in: context) == nil {
                do {
                    try CircuitBuilder.insert(draft, isCustom: false, in: context)
                } catch {
                    context.rollback()
                    throw error
                }
            }
        }
        try context.save()
    }
}
