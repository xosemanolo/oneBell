import Foundation
import SwiftData

enum SeedError: LocalizedError {
    case missingExercise(String)

    var errorDescription: String? {
        switch self {
        case .missingExercise(let name):
            "The sample circuit references \(name), which is not in the exercise library."
        }
    }
}

@MainActor
enum SeedService {
    /// Inserts the library and Home Circuit when the store has no exercises yet.
    /// Deleting the sample later does not bring it back; delete the app to reseed.
    static func seedIfNeeded(in context: ModelContext) throws {
        var probe = FetchDescriptor<Exercise>()
        probe.fetchLimit = 1
        if try !context.fetch(probe).isEmpty {
            return
        }

        var byName: [String: Exercise] = [:]
        var seenNames = Set<String>()
        byName.reserveCapacity(ExerciseLibrary.all.count)
        for seed in ExerciseLibrary.all {
            let name = try ExerciseName.canonical(seed.name)
            guard seenNames.insert(ExerciseName.key(name)).inserted else {
                throw ExerciseStoreError.duplicateName(name)
            }
            let exercise = Exercise(
                uuid: seed.id,
                name: name,
                movementType: seed.movementType,
                isUnilateral: seed.isUnilateral,
                notes: seed.notes,
                referenceVideoURL: seed.referenceVideoURL,
                isCustom: false
            )
            context.insert(exercise)
            byName[seed.name] = exercise
        }

        let blueprint = SampleCircuits.home
        let circuit = Circuit(
            uuid: blueprint.id,
            name: blueprint.name,
            rounds: blueprint.rounds,
            restBetweenRounds: blueprint.restBetweenRounds,
            notes: blueprint.notes,
            isSeeded: true
        )
        context.insert(circuit)

        for (offset, step) in blueprint.steps.enumerated() {
            guard let exercise = byName[step.exerciseName] else {
                throw SeedError.missingExercise(step.exerciseName)
            }
            let row = CircuitExercise(
                uuid: step.id,
                sortOrder: offset,
                targetReps: step.targetReps,
                countsPerSide: exercise.isUnilateral
            )
            context.insert(row)
            row.exercise = exercise
            row.circuit = circuit
        }

        try context.save()
    }
}
