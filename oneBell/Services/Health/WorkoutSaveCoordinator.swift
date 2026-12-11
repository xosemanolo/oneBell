import Foundation

/// Writes the History log first, then asks the recorder to save Health.
/// A Health failure never throws away the log.
@MainActor
struct WorkoutSaveCoordinator {
    var store: SwiftDataWorkoutLogStore
    var recorder: any WorkoutRecorder

    func save(session: WorkoutSession) async throws -> HealthSaveOutcome {
        let snapshot = try store.record(session.makeLogDraft())
        let outcome = await recorder.workoutDidFinish(
            session.healthContext(existingHealthWorkoutID: snapshot.healthWorkoutID)
        )
        if case .saved(let saved) = outcome {
            try? store.attachHealthWorkout(saved.id, toLog: snapshot.id)
        }
        return outcome
    }
}
