import Foundation

struct CircuitStepDraft: Identifiable, Equatable, Sendable {
    var id: UUID
    var exerciseID: UUID
    var exerciseName: String
    var targetReps: Int
    var countsPerSide: Bool
    /// `sortOrder` written on save. Always 0, 1, 2… after an edit.
    var position: Int
    var referenceVideoURL: String?

    var watchURL: URL? {
        try? ReferenceLink.parse(referenceVideoURL)
    }
}

struct CircuitDraft: Equatable, Sendable {
    var name: String
    var rounds: Int
    var restBetweenRounds: Int
    var steps: [CircuitStepDraft]
    /// Nil until the draft is saved over an existing circuit.
    var originalCircuitID: UUID?

    static func newCircuit() -> CircuitDraft {
        CircuitDraft(
            name: "",
            rounds: 3,
            restBetweenRounds: 60,
            steps: [],
            originalCircuitID: nil
        )
    }

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var validation: CircuitDraftValidation {
        if trimmedName.isEmpty { return .emptyName }
        if steps.isEmpty { return .noExercises }
        return .ready
    }

    var canSave: Bool { validation == .ready }

    mutating func addStep(
        exerciseID: UUID,
        exerciseName: String,
        countsPerSide: Bool,
        referenceVideoURL: String?,
        targetReps: Int = 10
    ) {
        steps.append(CircuitStepDraft(
            id: UUID(),
            exerciseID: exerciseID,
            exerciseName: exerciseName,
            targetReps: StepLimits.clampedReps(targetReps),
            countsPerSide: countsPerSide,
            position: steps.count,
            referenceVideoURL: referenceVideoURL
        ))
        renormalizePositions()
    }

    mutating func deleteSteps(at offsets: IndexSet) {
        steps.remove(atOffsets: offsets)
        renormalizePositions()
    }

    mutating func moveSteps(from source: IndexSet, to destination: Int) {
        steps.move(fromOffsets: source, toOffset: destination)
        renormalizePositions()
    }

    mutating func renormalizePositions() {
        for index in steps.indices {
            steps[index].position = index
        }
    }
}

enum CircuitDraftValidation: Equatable {
    case ready
    case emptyName
    case noExercises

    var message: String? {
        switch self {
        case .ready:
            nil
        case .emptyName:
            "Name the circuit before saving."
        case .noExercises:
            "Add at least one exercise."
        }
    }
}

enum CircuitSaveError: Error, Equatable, LocalizedError {
    case emptyName
    case noExercises
    case missingExercise
    case missingCircuit

    var errorDescription: String? {
        switch self {
        case .emptyName:
            CircuitDraftValidation.emptyName.message
        case .noExercises:
            CircuitDraftValidation.noExercises.message
        case .missingExercise:
            "One of the exercises is no longer on this phone."
        case .missingCircuit:
            "That circuit is no longer on this phone."
        }
    }
}
