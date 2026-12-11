import Foundation
import SwiftData

extension CircuitDraft {
    @MainActor
    init(circuit: Circuit) {
        self.name = circuit.name
        self.rounds = CircuitLimits.clampedRounds(circuit.rounds)
        self.restBetweenRounds = CircuitLimits.clampedRest(circuit.restBetweenRounds)
        self.originalCircuitID = circuit.uuid
        self.steps = circuit.orderedSteps.enumerated().compactMap { index, step in
            guard let exercise = step.exercise else { return nil }
            return CircuitStepDraft(
                id: step.uuid,
                exerciseID: exercise.uuid,
                exerciseName: exercise.name,
                targetReps: StepLimits.clampedReps(step.targetReps),
                countsPerSide: step.resolvedCountsPerSide,
                position: index,
                referenceVideoURL: exercise.referenceVideoURL
            )
        }
    }
}

@MainActor
final class SwiftDataCircuitStore {
    private let context: ModelContext

    init(context: ModelContext) {
        self.context = context
    }

    @discardableResult
    func save(_ draft: CircuitDraft) throws -> UUID {
        switch draft.validation {
        case .emptyName:
            throw CircuitSaveError.emptyName
        case .noExercises:
            throw CircuitSaveError.noExercises
        case .ready:
            break
        }

        do {
            return try write(draft)
        } catch {
            context.rollback()
            throw error
        }
    }

    private func write(_ draft: CircuitDraft) throws -> UUID {
        let circuit: Circuit
        if let existingID = draft.originalCircuitID {
            guard let existing = try fetchCircuit(id: existingID) else {
                throw CircuitSaveError.missingCircuit
            }
            circuit = existing
        } else {
            circuit = Circuit(
                name: draft.trimmedName,
                rounds: CircuitLimits.clampedRounds(draft.rounds),
                restBetweenRounds: CircuitLimits.clampedRest(draft.restBetweenRounds)
            )
            context.insert(circuit)
        }

        circuit.name = draft.trimmedName
        circuit.rounds = CircuitLimits.clampedRounds(draft.rounds)
        circuit.restBetweenRounds = CircuitLimits.clampedRest(draft.restBetweenRounds)

        let existingSteps = Dictionary(uniqueKeysWithValues: circuit.steps.map { ($0.uuid, $0) })
        var retained = Set<UUID>()
        for (index, step) in draft.steps.enumerated() {
            guard let exercise = try fetchExercise(id: step.exerciseID) else {
                throw CircuitSaveError.missingExercise
            }
            let reps = StepLimits.clampedReps(step.targetReps)
            if let row = existingSteps[step.id] {
                row.sortOrder = index
                row.targetReps = reps
                row.countsPerSide = step.countsPerSide
                row.exercise = exercise
                retained.insert(row.uuid)
            } else {
                let row = CircuitExercise(
                    uuid: step.id,
                    sortOrder: index,
                    targetReps: reps,
                    countsPerSide: step.countsPerSide
                )
                context.insert(row)
                row.exercise = exercise
                row.circuit = circuit
                retained.insert(row.uuid)
            }
        }
        for row in circuit.steps where !retained.contains(row.uuid) {
            context.delete(row)
        }

        try context.save()
        return circuit.uuid
    }

    /// Persists rounds and rest immediately. The detail screen uses this so Start sees the new values.
    func updateSessionSettings(_ circuit: Circuit, rounds: Int, restBetweenRounds: Int) throws {
        circuit.rounds = CircuitLimits.clampedRounds(rounds)
        circuit.restBetweenRounds = CircuitLimits.clampedRest(restBetweenRounds)
        try context.save()
    }

    @discardableResult
    func duplicate(_ circuit: Circuit) throws -> Circuit {
        let copy = Circuit(
            name: "Copy of \(circuit.name)",
            rounds: CircuitLimits.clampedRounds(circuit.rounds),
            restBetweenRounds: CircuitLimits.clampedRest(circuit.restBetweenRounds),
            notes: circuit.notes,
            isSeeded: false
        )
        context.insert(copy)
        for step in circuit.orderedSteps {
            let row = CircuitExercise(
                sortOrder: step.sortOrder,
                targetReps: StepLimits.clampedReps(step.targetReps),
                countsPerSide: step.resolvedCountsPerSide
            )
            context.insert(row)
            row.exercise = step.exercise
            row.circuit = copy
        }
        try context.save()
        return copy
    }

    func delete(_ circuit: Circuit) throws {
        context.delete(circuit)
        try context.save()
    }

    private func fetchCircuit(id: UUID) throws -> Circuit? {
        try context.fetch(FetchDescriptor<Circuit>()).first { $0.uuid == id }
    }

    private func fetchExercise(id: UUID) throws -> Exercise? {
        try context.fetch(FetchDescriptor<Exercise>()).first { $0.uuid == id }
    }
}
