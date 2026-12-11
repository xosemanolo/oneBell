import Foundation
import SwiftData

enum CircuitBuilderError: Error, Equatable, Sendable {
    case unknownExercise(catalogID: String)
    case duplicateCatalogID(catalogID: String)
}

/// Writes a `CircuitDraft` into SwiftData. The seeder and, later, the generator
/// both come through here so saving a circuit has one path.
@MainActor
enum CircuitBuilder {
    @discardableResult
    static func insert(
        _ draft: CircuitDraft,
        isCustom: Bool,
        in context: ModelContext
    ) throws -> Circuit {
        if try ModelLookup.circuit(catalogID: draft.id, in: context) != nil {
            throw CircuitBuilderError.duplicateCatalogID(catalogID: draft.id)
        }

        var exercises: [Exercise] = []
        exercises.reserveCapacity(draft.steps.count)
        for step in draft.steps {
            guard let exercise = try ModelLookup.exercise(catalogID: step.exerciseCatalogID, in: context) else {
                throw CircuitBuilderError.unknownExercise(catalogID: step.exerciseCatalogID)
            }
            exercises.append(exercise)
        }

        let circuit = Circuit(
            catalogID: draft.id,
            name: draft.name,
            rounds: draft.rounds,
            restBetweenRounds: draft.restBetweenRounds,
            notes: draft.notes,
            isCustom: isCustom
        )
        context.insert(circuit)

        for (index, step) in draft.steps.enumerated() {
            let link = CircuitExercise(position: index, targetReps: step.targetReps)
            link.exercise = exercises[index]
            context.insert(link)
            circuit.steps.append(link)
        }

        return circuit
    }
}
