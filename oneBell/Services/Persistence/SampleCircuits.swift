import Foundation

/// Circuits inserted on first launch. Rest between rounds is a starting default
/// (60 seconds); the owner's routine specifies the moves, reps, and round count.
enum SampleCircuits {
    /// 3 rounds: corkscrews 10/side, thrusters 10, row plus rotation into high
    /// pull plus rotation 10/side, clean to prisoner squats 10, single-arm
    /// swing squats 10/side.
    static let floorFive = CircuitDraft(
        id: "circuit.floor-five",
        name: "Floor Five",
        rounds: 3,
        restBetweenRounds: 60,
        notes: "Five moves, 10 reps, 3 rounds. Per-side moves count 10 each side. A starting point for a session of about 30 minutes.",
        steps: [
            CircuitDraft.Step(exerciseCatalogID: "kb.corkscrew", targetReps: 10),
            CircuitDraft.Step(exerciseCatalogID: "kb.thruster", targetReps: 10),
            CircuitDraft.Step(exerciseCatalogID: "kb.row-rotate-high-pull", targetReps: 10),
            CircuitDraft.Step(exerciseCatalogID: "kb.clean-to-prisoner-squat", targetReps: 10),
            CircuitDraft.Step(exerciseCatalogID: "kb.single-arm-swing-squat", targetReps: 10),
        ]
    )

    static let all: [CircuitDraft] = [floorFive]
}
