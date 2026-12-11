import Foundation

/// Local workout history. The player will call `record` when a session ends.
/// Reads on screen use SwiftData `@Query` so the list stays live.
@MainActor
protocol WorkoutLogging {
    func record(_ draft: WorkoutLogDraft) throws -> WorkoutLogSnapshot
    func recent(limit: Int) throws -> [WorkoutLogSnapshot]
    /// Weight from the latest log that included this exercise, if that log recorded one.
    func lastWeight(forExerciseID id: UUID) throws -> BellWeight?
}
