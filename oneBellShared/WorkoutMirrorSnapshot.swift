import Foundation

enum WorkoutMirrorSnapshot {
    /// Display message for the current phone session. Rest is quantized to whole seconds.
    static func message(
        isFinished: Bool,
        isPaused: Bool,
        showsRest: Bool,
        restRemaining: TimeInterval?,
        roundIndex: Int?,
        restNextRound: Int?,
        totalRounds: Int,
        exerciseName: String,
        targetReps: Int
    ) -> WorkoutMirrorMessage {
        if isFinished {
            return .end
        }
        let total = max(totalRounds, 1)
        if showsRest {
            let next = (restNextRound ?? 0) + 1
            let remaining = (restRemaining ?? 0).rounded(.up)
            return .rest(
                remaining: max(0, remaining),
                nextRound: next,
                totalRounds: total,
                isPaused: isPaused
            )
        }
        let round = (roundIndex ?? 0) + 1
        return .currentExercise(
            name: exerciseName,
            targetReps: targetReps,
            round: round,
            totalRounds: total,
            isPaused: isPaused
        )
    }
}
